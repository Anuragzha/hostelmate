// Template Firebase Cloud Messaging Web Service Worker.
// Copy to web/firebase-messaging-sw.js (never commit real keys) and populate values.
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: '__FIREBASE_API_KEY__',
  authDomain: '__FIREBASE_AUTH_DOMAIN__',
  projectId: '__FIREBASE_PROJECT_ID__',
  storageBucket: '__FIREBASE_STORAGE_BUCKET__',
  messagingSenderId: '__FIREBASE_MESSAGING_SENDER_ID__',
  appId: '__FIREBASE_APP_ID__',
  measurementId: '__FIREBASE_MEASUREMENT_ID__'
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notification = payload.notification || {};
  const data = payload.data || {};
  const title = notification.title || data.title || 'HostelMate';
  const body = notification.body || data.body || 'You have a new update.';
  const route = data.route_target || '/inbox';

  self.registration.showNotification(title, {
    body,
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    data: { route_target: route },
  });
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const targetRoute =
    (event.notification &&
      event.notification.data &&
      event.notification.data.route_target) ||
    '/inbox';

  event.waitUntil(
    clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then((windowClients) => {
        for (const client of windowClients) {
          if ('focus' in client) {
            client.focus();
            client.postMessage({ type: 'hm_navigate', route: targetRoute });
            return;
          }
        }
        if (clients.openWindow) {
          return clients.openWindow(targetRoute);
        }
      })
  );
});
