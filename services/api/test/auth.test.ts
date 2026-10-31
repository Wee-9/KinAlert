import test from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPair, SignJWT } from 'jose';
import { createTokenVerifier } from '../src/auth.ts';

test('Firebase verification accepts a signed token for exactly the configured project', async () => {
  const { publicKey, privateKey } = await generateKeyPair('RS256');
  const token = await new SignJWT({}).setProtectedHeader({ alg: 'RS256' }).setSubject('alice')
    .setIssuer('https://securetoken.google.com/resq-test').setAudience('resq-test').setExpirationTime('5m').sign(privateKey);
  assert.equal(await createTokenVerifier('resq-test', async () => publicKey)(token), 'alice');
  await assert.rejects(createTokenVerifier('other-project', async () => publicKey)(token));
});
test('expired or unsigned tokens never authenticate', async () => {
  const { publicKey, privateKey } = await generateKeyPair('RS256');
  const verify = createTokenVerifier('resq-test', async () => publicKey);
  const expired = await new SignJWT({}).setProtectedHeader({ alg: 'RS256' }).setSubject('alice')
    .setIssuer('https://securetoken.google.com/resq-test').setAudience('resq-test').setExpirationTime(1).sign(privateKey);
  await assert.rejects(verify(expired));
  await assert.rejects(verify('eyJhbGciOiJub25lIn0.eyJzdWIiOiJhbGljZSJ9.'));
});
