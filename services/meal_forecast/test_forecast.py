import unittest
from datetime import date, timedelta
from fastapi.testclient import TestClient

from app import HistoricalMealDay, _firestore_value, app, evaluate_and_predict


class MealForecastTests(unittest.TestCase):
    def test_insufficient_history_gate(self) -> None:
        days = [
            HistoricalMealDay(
                service_date=date(2026, 11, 1) + timedelta(days=i),
                confirmed_bookings=100,
                actual_diners=95,
            )
            for i in range(6)
        ]
        res = evaluate_and_predict(
            days, upcoming_bookings=110, target_date=date(2026, 11, 10)
        )
        self.assertEqual(res.status, "insufficient_history")
        self.assertIsNone(res.predicted_diners)

    def test_ridge_model_evaluates_against_baseline_when_history_sufficient(self) -> None:
        days = []
        for i in range(21):
            bookings = 120 + (i % 7) * 5
            actual = int(bookings * 0.92) + (2 if i % 2 == 0 else -1)
            days.append(
                HistoricalMealDay(
                    service_date=date(2026, 11, 1) + timedelta(days=i),
                    confirmed_bookings=bookings,
                    actual_diners=actual,
                )
            )
        res = evaluate_and_predict(
            days, upcoming_bookings=135, target_date=date(2026, 11, 22)
        )
        self.assertEqual(res.status, "ready")
        self.assertIsNotNone(res.predicted_diners)
        self.assertIsNotNone(res.model_mae)
        self.assertIsNotNone(res.baseline_mae)
        self.assertEqual(len(res.weekly_series), 7)

    def test_auth_required_on_endpoint(self) -> None:
        client = TestClient(app)
        resp = client.post(
            "/forecast", json={"hostel_id": "h1", "meal_type": "dinner"}
        )
        self.assertEqual(resp.status_code, 401)

    def test_health_and_cors_preflight(self) -> None:
        client = TestClient(app)
        health = client.get("/health")
        self.assertEqual(health.status_code, 200)
        self.assertEqual(health.json(), {"status": "ok"})
        preflight = client.options(
            "/forecast",
            headers={
                "Origin": "https://hostelmate.pages.dev",
                "Access-Control-Request-Method": "POST",
                "Access-Control-Request-Headers": "Authorization,Content-Type",
            },
        )
        self.assertEqual(preflight.status_code, 200)
        self.assertIn("access-control-allow-origin", preflight.headers)

    def test_firestore_value_decoder(self) -> None:
        self.assertEqual(_firestore_value({"stringValue": "2026-12-14"}), "2026-12-14")
        self.assertEqual(_firestore_value({"integerValue": "42"}), 42)
        self.assertEqual(
            _firestore_value({"arrayValue": {"values": [{"stringValue": "u1"}, {"stringValue": "u2"}]}}),
            ["u1", "u2"],
        )


if __name__ == "__main__":
    unittest.main()
