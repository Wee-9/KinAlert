import { initializeApp } from 'firebase/app';
import { getMessaging, onBackgroundMessage } from 'firebase/messaging/sw';
import { familyNotification } from './notification.mjs';
import { routeNotification, replayPendingRoute, acceptPendingRoute } from './notification_route.mjs';
const pendingRoutes = new Map();

self.addEventListener('notificationclick', event => {
  event.notification.close();
  event.waitUntil(routeNotification(event.notification.data, self.location.origin, self.clients, pendingRoutes));
});
// Replay when a loading client installs its bridge. Acceptance means queued,
// never provider delivery, opened or acknowledgment. Never reload a live SOS.
self.addEventListener('message', event => {
  if(event.data?.kind==='kinalert-client-ready')replayPendingRoute(event.source,self.location.origin,pendingRoutes);
  if(event.data?.kind==='kinalert-route-accepted')acceptPendingRoute(event.source,event.data,pendingRoutes);
});
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));
importScripts('/app-config.js');
const config = self.KINALERT_CONFIG;
if (config?.firebase?.projectId && config.firebase.apiKey) {
  const messaging = getMessaging(initializeApp(config.firebase));
  onBackgroundMessage(messaging, payload => {
    if (payload.notification) return; // Avoid showing twice for provider notification payloads.
    const message = familyNotification(payload.data);
    return self.registration.showNotification(message.title, message.options);
  });
}
