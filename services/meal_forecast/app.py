"""Server-side HostelMate Meal Demand Forecast Service (FastAPI + scikit-learn).

Strictly separates confirmed bookings from ML predictions, refuses to fabricate
forecasts when historical meal check-in data is insufficient (< 14 days), and
evaluates Ridge regression against a rolling-mean baseline using chronological split.
"""

from __future__ import annotations

import os
from datetime import date, datetime
from typing import Literal

import httpx
import numpy as np
from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sklearn.linear_model import Ridge
from sklearn.metrics import mean_absolute_error

MIN_HISTORY_DAYS = 14

app = FastAPI(title="HostelMate Meal Forecast Service", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)


class ForecastRequest(BaseModel):
    hostel_id: str = Field(min_length=1)
    meal_type: Literal["breakfast", "lunch", "dinner"]


class HistoricalMealDay(BaseModel):
    service_date: date
    confirmed_bookings: int = Field(ge=0)
    actual_diners: int = Field(ge=0)


class ForecastPointOut(BaseModel):
    label: str
    plates: float


class ForecastResponse(BaseModel):
    status: Literal["ready", "insufficient_history"]
    message: str
    predicted_diners: int | None = None
    model_mae: float | None = None
    baseline_mae: float | None = None
    weekly_series: list[ForecastPointOut] = []


def evaluate_and_predict(
    history: list[HistoricalMealDay],
    upcoming_bookings: int,
    target_date: date,
) -> ForecastResponse:
    ordered = sorted(history, key=lambda d: d.service_date)
    if len(ordered) < MIN_HISTORY_DAYS:
        return ForecastResponse(
            status="insufficient_history",
            message=(
                f"Only {len(ordered)} historical service days recorded; at least "
                f"{MIN_HISTORY_DAYS} days required to evaluate model against baseline."
            ),
        )

    y = np.array([d.actual_diners for d in ordered], dtype=float)
    X_rows = []
    baseline_preds = []

    for i, day in enumerate(ordered):
        dow = [1.0 if day.service_date.weekday() == k else 0.0 for k in range(7)]
        window = y[max(0, i - 7) : i]
        rolling = float(np.mean(window)) if len(window) > 0 else float(y[0])
        baseline_preds.append(rolling)
        X_rows.append([*dow, rolling, float(day.confirmed_bookings)])

    X = np.array(X_rows, dtype=float)
    split = max(7, int(len(ordered) * 0.75))
    if len(ordered) - split < 3:
        split = len(ordered) - 3

    X_train, X_val = X[:split], X[split:]
    y_train, y_val = y[:split], y[split:]
    base_val = np.array(baseline_preds[split:], dtype=float)

    model = Ridge(alpha=1.0)
    model.fit(X_train, y_train)
    val_preds = np.clip(model.predict(X_val), 0, None)

    model_mae = float(mean_absolute_error(y_val, val_preds))
    baseline_mae = float(mean_absolute_error(y_val, base_val))

    if model_mae > baseline_mae * 1.15:
        return ForecastResponse(
            status="insufficient_history",
            message=(
                f"Model MAE ({model_mae:.1f}) did not outperform rolling baseline "
                f"({baseline_mae:.1f}); withholding forecast until more data accrues."
            ),
            model_mae=round(model_mae, 2),
            baseline_mae=round(baseline_mae, 2),
        )

    # Fit on all available verified history for next-service inference
    model.fit(X, y)
    next_dow = [1.0 if target_date.weekday() == k else 0.0 for k in range(7)]
    next_rolling = float(np.mean(y[-7:]))
    next_x = np.array([[*next_dow, next_rolling, float(upcoming_bookings)]], dtype=float)
    predicted = int(round(max(0.0, float(model.predict(next_x)[0]))))

    recent_7 = ordered[-7:]
    series = [
        ForecastPointOut(
            label=d.service_date.strftime("%a"),
            plates=float(d.actual_diners),
        )
        for d in recent_7
    ]

    return ForecastResponse(
        status="ready",
        message=f"Validated Ridge model (MAE {model_mae:.1f} vs baseline {baseline_mae:.1f}).",
        predicted_diners=predicted,
        model_mae=round(model_mae, 2),
        baseline_mae=round(baseline_mae, 2),
        weekly_series=series,
    )


def _firestore_value(field: dict | None) -> object:
    if not isinstance(field, dict):
        return None
    if "stringValue" in field:
        return field["stringValue"]
    if "integerValue" in field:
        return int(field["integerValue"])
    if "doubleValue" in field:
        return float(field["doubleValue"])
    if "arrayValue" in field:
        values = field["arrayValue"].get("values", [])
        return [_firestore_value(v) for v in values]
    return None


async def _fetch_firestore_history(
    hostel_id: str, meal_type: str, auth_header: str
) -> tuple[list[HistoricalMealDay], int]:
    project_id = os.getenv("FIREBASE_PROJECT_ID", "").strip()
    if not project_id:
        return [], 0

    headers = {"Authorization": auth_header}
    query_payload = {
        "structuredQuery": {
            "from": [{"collectionId": "meal_schedules"}],
            "where": {
                "compositeFilter": {
                    "op": "AND",
                    "filters": [
                        {
                            "fieldFilter": {
                                "field": {"fieldPath": "hostel_id"},
                                "op": "EQUAL",
                                "value": {"stringValue": hostel_id},
                            }
                        },
                        {
                            "fieldFilter": {
                                "field": {"fieldPath": "meal_type"},
                                "op": "EQUAL",
                                "value": {"stringValue": meal_type},
                            }
                        },
                    ],
                }
            },
            "orderBy": [
                {"field": {"fieldPath": "service_date"}, "direction": "ASCENDING"}
            ],
        }
    }

    async with httpx.AsyncClient(timeout=10.0) as client:
        sched_res = await client.post(
            f"https://firestore.googleapis.com/v1/projects/{project_id}/databases/(default)/documents:runQuery",
            headers=headers,
            json=query_payload,
        )
        if sched_res.status_code >= 400:
            raise HTTPException(
                status_code=sched_res.status_code, detail="Upstream query failed"
            )
        rows = sched_res.json()

    today_str = date.today().isoformat()
    history: list[HistoricalMealDay] = []
    upcoming_bookings = 0

    for item in rows:
        doc = item.get("document") if isinstance(item, dict) else None
        if not isinstance(doc, dict):
            continue
        fields = doc.get("fields", {})
        svc_str = str(_firestore_value(fields.get("service_date")) or "")
        if not svc_str:
            continue
        booked_ids = _firestore_value(fields.get("booked_user_ids"))
        checked_in_ids = _firestore_value(fields.get("checked_in_user_ids"))
        confirmed_count = _firestore_value(fields.get("confirmed_bookings_count"))
        bookings = (
            len(booked_ids)
            if isinstance(booked_ids, list)
            else int(confirmed_count or 0)
        )
        checkins = len(checked_in_ids) if isinstance(checked_in_ids, list) else 0

        if svc_str >= today_str:
            upcoming_bookings = bookings
        elif checkins > 0:
            history.append(
                HistoricalMealDay(
                    service_date=datetime.strptime(svc_str[:10], "%Y-%m-%d").date(),
                    confirmed_bookings=bookings,
                    actual_diners=checkins,
                )
            )
    return history, upcoming_bookings


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/forecast", response_model=ForecastResponse)
async def forecast(
    req: ForecastRequest,
    authorization: str = Header(default=""),
) -> ForecastResponse:
    if not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Bearer token required")

    history, upcoming = await _fetch_firestore_history(
        req.hostel_id, req.meal_type, authorization
    )
    return evaluate_and_predict(history, upcoming, date.today())
