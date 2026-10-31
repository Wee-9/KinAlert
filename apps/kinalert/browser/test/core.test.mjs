import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizePosition, pushPrerequisite } from '../src/core.mjs';

test('GPS keeps real coordinates, accuracy and capture time', () => {
  assert.deepEqual(normalizePosition({ coords: { latitude: 13.7563, longitude: 100.5018, accuracy: 18 }, timestamp: 1000 }), {
    latitude: 13.7563, longitude: 100.5018, accuracyMeters: 18, capturedAt: '1970-01-01T00:00:01.000Z',
  });
});
test('GPS rejects invalid ranges instead of reporting a fake location', () => {
  assert.throws(() => normalizePosition({ coords: { latitude: 100, longitude: 20, accuracy: 5 }, timestamp: 1000 }));
});
test('iPhone browser tab requires Home Screen before Push', () => {
  assert.equal(pushPrerequisite({ secure: true, supported: true, ios: true, standalone: false }), 'requires_home_screen');
});
test('insecure page cannot report Push ready', () => {
  assert.equal(pushPrerequisite({ secure: false, supported: true, ios: false, standalone: false }), 'requires_https');
});
