// Builds the known-answer values used in source/tests/VaultTests.mc.
//
// This is a second, independent implementation of the vault format with the
// crypto of Node.js. If the watch code produces the same bytes, both follow
// the description in SECURITY.md.
//
//   node tools/make-test-vectors.mjs
import { createCipheriv, createHmac } from "node:crypto";

const hmac = (key, ...parts) => {
    const mac = createHmac("sha256", key);
    parts.forEach((part) => mac.update(part));
    return mac.digest();
};

const code = Buffer.from("7294018365");
const deviceId = Buffer.from("ac915d426451c88e8ea691fa412f9af9c21b4d12");
const salt = Buffer.from("000102030405060708090a0b0c0d0e0f", "hex");
const iv = Buffer.from("f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff", "hex");
const text = Buffer.from("Correct Horse 9!");
const units = 3;

const message = Buffer.alloc(units * 4096);
for (let i = 0; i < message.length; i += 16) salt.copy(message, i);
const seed = hmac(Buffer.concat([code, Buffer.from([0]), deviceId]), message);

const frame = Buffer.alloc(256);
frame[0] = text.length;
text.copy(frame, 1);
const cipher = createCipheriv("aes-256-cbc", hmac(seed, "enc"), iv).setAutoPadding(false);
const ciphertext = Buffer.concat([cipher.update(frame), cipher.final()]);

const header = Buffer.alloc(6);
header[0] = 2;
header[1] = 1;
header.writeUInt32BE(units, 2);
const body = Buffer.concat([header, salt, iv, ciphertext]);
const file = Buffer.concat([body, hmac(hmac(seed, "mac"), body)]);

console.log("seed", seed.toString("hex"));
console.log("file", file.toString("hex"));
