import { importPKCS8, SignJWT } from 'jose';
import type { ApiEnv } from './env.ts';
let cached: { email: string; token: string; until: number } | undefined;

export async function accessToken(env: ApiEnv): Promise<string> {
  const email = env.FIREBASE_CLIENT_EMAIL;
  if (!email || !env.FIREBASE_PRIVATE_KEY) throw new Error('missing_server_credentials');
  if (cached?.email === email && cached.until > Date.now()) return cached.token;
  const key = await importPKCS8(env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'), 'RS256');
  const assertion = await new SignJWT({ scope: 'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging' })
    .setProtectedHeader({ alg: 'RS256' }).setIssuer(email).setSubject(email)
    .setAudience('https://oauth2.googleapis.com/token').setIssuedAt().setExpirationTime('50m').sign(key);
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST', body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error('credential_exchange_failed');
  const value = await response.json() as { access_token: string; expires_in: number };
  if (!value.access_token) throw new Error('credential_exchange_failed');
  cached = { email, token: value.access_token, until: Date.now() + Math.max(0, value.expires_in - 300) * 1000 };
  return cached.token;
}
