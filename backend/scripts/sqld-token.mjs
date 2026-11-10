// Creates the Ed25519 key pair sqld uses to check tokens (once), then prints a
// signed token for DATABASE_AUTH_TOKEN. Keys live in .data/ (git-ignored).
//
//   node scripts/sqld-token.mjs            # token valid for 90 days
//   node scripts/sqld-token.mjs --days 7
import { generateKeyPairSync, createPrivateKey, sign } from 'node:crypto';
import {
  existsSync,
  mkdirSync,
  readFileSync,
  writeFileSync,
  chmodSync,
} from 'node:fs';

const dir = new URL('../.data/', import.meta.url);
const privatePath = new URL('sqld-jwt-private.pem', dir);
const publicPath = new URL('sqld-jwt-public.pem', dir);

mkdirSync(dir, { recursive: true });
if (!existsSync(privatePath)) {
  const { privateKey, publicKey } = generateKeyPairSync('ed25519');
  writeFileSync(
    privatePath,
    privateKey.export({ type: 'pkcs8', format: 'pem' }),
  );
  chmodSync(privatePath, 0o600);
  writeFileSync(publicPath, publicKey.export({ type: 'spki', format: 'pem' }));
  console.error('Created a new key pair in .data/');
}

const daysArg = process.argv.indexOf('--days');
const days = daysArg > -1 ? Number(process.argv[daysArg + 1]) : 90;
const b64 = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const now = Math.floor(Date.now() / 1000);
const unsigned = `${b64({ alg: 'EdDSA', typ: 'JWT' })}.${b64({ iat: now, exp: now + days * 86400 })}`;
const signature = sign(
  null,
  Buffer.from(unsigned),
  createPrivateKey(readFileSync(privatePath)),
);
console.log(`${unsigned}.${signature.toString('base64url')}`);
