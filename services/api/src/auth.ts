import { createRemoteJWKSet, jwtVerify } from 'jose';
import type { JWTVerifyGetKey } from 'jose';
const firebaseKeys = createRemoteJWKSet(new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));
export function createTokenVerifier(projectId: string, keys: JWTVerifyGetKey = firebaseKeys): (token: string) => Promise<string> {
  return async token => {
    const { payload } = await jwtVerify(token, keys, {
      algorithms: ['RS256'], issuer: `https://securetoken.google.com/${projectId}`, audience: projectId,
    });
    if (typeof payload.sub !== 'string' || !payload.sub || payload.sub.length > 128) throw new Error('invalid_subject');
    return payload.sub;
  };
}
