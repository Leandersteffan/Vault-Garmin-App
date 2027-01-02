// Builds the known-answer values used in source/tests/VaultTests.mc.
//
// This is a second, independent implementation of the vault format with the
// crypto of Node.js. If the watch code produces the same bytes, both follow
// the description in SECURITY.md.
//
//   node tools/make-test-vectors.mjs
import { createCipheriv, createHash, createHmac } from "node:crypto";

const hmac = (key, ...parts) => {
    const mac = createHmac("sha256", key);
    parts.forEach((part) => mac.update(part));
    return mac.digest();
};

const deviceId = Buffer.from("ac915d426451c88e8ea691fa412f9af9c21b4d12");
const salt = Buffer.from("000102030405060708090a0b0c0d0e0f", "hex");
const units = 3;

const header = Buffer.alloc(22);
header[0] = 3;
header[1] = 1;
header.writeUInt32BE(units, 2);
salt.copy(header, 6);

const seedFor = (code) => {
    const message = Buffer.alloc(units * 4096);
    for (let i = 0; i < message.length; i += 16) salt.copy(message, i);
    return hmac(Buffer.concat([Buffer.from(code), Buffer.from([0]), deviceId]), message);
};

const frame = (hasDecoy, entries) => {
    const bytes = Buffer.alloc(2048);
    let at = 0;
    bytes[at++] = hasDecoy ? 1 : 0;
    bytes[at++] = entries.length;
    for (const part of entries.flat()) {
        bytes[at++] = part.length;
        at += bytes.write(part, at, "latin1");
    }
    return bytes;
};

const slot = (number, code, iv, plain) => {
    const seed = seedFor(code);
    const cipher = createCipheriv("aes-256-cbc", hmac(seed, "enc"), iv).setAutoPadding(false);
    const body = Buffer.concat([iv, cipher.update(plain), cipher.final()]);
    return Buffer.concat([body, hmac(hmac(seed, "mac"), header, Buffer.from([number]), body)]);
};

const file = Buffer.concat([
    header,
    slot(0, "7294018365", Buffer.from("f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff", "hex"),
        frame(true, [["Passwords", "Correct Horse 9!"], ["Bank account", "DE00 1234\x01"]])),
    slot(1, "blue7", Buffer.from("e0e1e2e3e4e5e6e7e8e9eaebecedeeef", "hex"),
        frame(false, [["Note", "Buy milk"]])),
]);

console.log("size ", file.length);
console.log("real ", seedFor("7294018365").toString("hex"));
console.log("decoy", seedFor("blue7").toString("hex"));
console.log("file ", createHash("sha256").update(file).digest("hex"));
