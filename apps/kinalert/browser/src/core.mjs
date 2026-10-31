export function normalizePosition(position) {
  const { latitude, longitude, accuracy } = position.coords;
  if (![latitude, longitude, accuracy, position.timestamp].every(Number.isFinite)
      || Math.abs(latitude) > 90 || Math.abs(longitude) > 180 || accuracy < 0) {
    throw new Error('invalid_position');
  }
  return { latitude, longitude, accuracyMeters: accuracy, capturedAt: new Date(position.timestamp).toISOString() };
}
export function pushPrerequisite({ secure, supported, ios, standalone }) {
  if (!secure) return 'requires_https';
  if (ios && !standalone) return 'requires_home_screen';
  return supported ? 'ready' : 'unsupported';
}
