import Toybox.Application;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.Test;

// Run with a test build, see README.md. The expected values come from
// tools/make-test-vectors.mjs, which does not share any code with the app.
(:test)
module VaultTests {

    const SEED = "75e0c5b9e9e27c411e84161dfe0773129cfebe226e2ac5fe2aca283799c9e131";
    const FILE = "020100000003000102030405060708090a0b0c0d0e0ff0f1f2f3f4f5f6f7f8f9fafbfcfdfefffa6d54756ba634077549712399dd357bb33a88141ef269bca7712622d0b67a420bceb42009b45751ffad8831c436561364f75bcc1222c3af1709254eac67a0049b2861f48c0e8bcc77f8bbc1f90e67d6ecc374b44317bb7bb0812c1a4d377ebedb0890b5d2dc3e9b225311d9d2069a2d0592b023cfa47edb10c0f8689a0ae25f43a950f38734371287948ef74b66fad6c11ef6016b75bba76e162f2a881e43741c55e71908a92175552a3d73c9fdfda0d468d4704e4fe72c4cd527ef8433231a30123dd9c44294a9e3f7a4552a364a036ad86cef066e5e01c03c71a7fdb6172e5d8eb40f63b136c4e67e5856aab24695f8a38935e6f996f1833b72afc1144c7267b2caa79543b76b31aaa61041c59ef368fbea1271f727b7d5728782b5a6812b";
    const DEVICE = "ac915d426451c88e8ea691fa412f9af9c21b4d12";
    const CODE = "7294018365";
    const SALT = "000102030405060708090a0b0c0d0e0f";
    const IV = "f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff";
    const TEXT = "Correct Horse 9!";

    function hex(value as String) as ByteArray {
        return StringUtil.convertEncodedString(value, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_HEX,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY
        }) as ByteArray;
    }

    function ascii(value as String) as ByteArray {
        var bytes = []b;
        var chars = value.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            bytes.add(chars[i].toNumber());
        }
        return bytes;
    }

    function seedFor(code as String, device as String?, salt as ByteArray, units as Number) as ByteArray {
        var deriver = new KeyDeriver(ascii(code), device, salt);
        while (deriver.units() < units) {
            deriver.runSlice(units);
        }
        return deriver.seed();
    }

    function buffer(value as String) as TextBuffer {
        var result = new TextBuffer(VaultCrypto.TEXT_MAX);
        var bytes = ascii(value);
        for (var i = 0; i < bytes.size(); i++) {
            result.add(bytes[i]);
        }
        return result;
    }

    function reads(file as VaultFile?, keys as Array<ByteArray>, expected as String) as Boolean {
        var text = new [VaultCrypto.TEXT_MAX]b;
        if (file == null) {
            return false;
        }
        var length = file.open(keys, text);
        return length == expected.length() && VaultCrypto.equal(text.slice(0, length), ascii(expected));
    }
}

// RFC 4231, test case 2.
(:test)
function hmacMatchesRfc(logger as Test.Logger) as Boolean {
    var tag = VaultCrypto.hmac(VaultTests.ascii("Jefe"), VaultTests.ascii("what do ya want for nothing?"));
    return VaultCrypto.equal(tag, VaultTests.hex("5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"));
}

(:test)
function keyMatchesIndependentImplementation(logger as Test.Logger) as Boolean {
    var seed = VaultTests.seedFor(VaultTests.CODE, VaultTests.DEVICE, VaultTests.hex(VaultTests.SALT), 3);
    return VaultCrypto.equal(seed, VaultTests.hex(VaultTests.SEED));
}

(:test)
function fileMatchesIndependentImplementation(logger as Test.Logger) as Boolean {
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    var text = VaultTests.buffer(VaultTests.TEXT);
    var file = VaultFile.seal(1, 3, VaultTests.hex(VaultTests.SALT), keys, text.bytes, text.length, VaultTests.hex(VaultTests.IV));
    return VaultCrypto.equal(file.bytes(), VaultTests.hex(VaultTests.FILE))
        && VaultTests.reads(VaultFile.parse(VaultTests.hex(VaultTests.FILE)), keys, VaultTests.TEXT);
}

(:test)
function wrongCodeDeviceSaltOrCostFails(logger as Test.Logger) as Boolean {
    var file = VaultFile.parse(VaultTests.hex(VaultTests.FILE));
    var salt = VaultTests.hex(VaultTests.SALT);
    var otherSalt = VaultTests.hex(VaultTests.IV);
    var seeds = [
        VaultTests.seedFor("7294018366", VaultTests.DEVICE, salt, 3),
        VaultTests.seedFor(VaultTests.CODE, "bc915d426451c88e8ea691fa412f9af9c21b4d12", salt, 3),
        VaultTests.seedFor(VaultTests.CODE, null, salt, 3),
        VaultTests.seedFor(VaultTests.CODE, VaultTests.DEVICE, otherSalt, 3),
        VaultTests.seedFor(VaultTests.CODE, VaultTests.DEVICE, salt, 2)
    ] as Array<ByteArray>;
    for (var i = 0; i < seeds.size(); i++) {
        if (VaultTests.reads(file, VaultCrypto.splitSeed(seeds[i]), VaultTests.TEXT)) {
            logger.error("opened with wrong input " + i);
            return false;
        }
    }
    return true;
}

// Flips one bit in every single byte of the file.
(:test)
function everyDamagedByteIsDetected(logger as Test.Logger) as Boolean {
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    var bytes = VaultTests.hex(VaultTests.FILE);
    for (var i = 0; i < bytes.size(); i++) {
        bytes[i] = bytes[i] ^ 1;
        var file = VaultFile.parse(bytes.slice(0, null));
        if (file != null && file.open(keys, new [VaultCrypto.TEXT_MAX]b) >= 0) {
            logger.error("change not detected in byte " + i);
            return false;
        }
        bytes[i] = bytes[i] ^ 1;
    }
    return true;
}

(:test)
function brokenFilesAreRejected(logger as Test.Logger) as Boolean {
    var good = VaultTests.hex(VaultTests.FILE);
    var oldVersion = good.slice(0, null);
    oldVersion[0] = 1;
    var tooExpensive = good.slice(0, null);
    tooExpensive[2] = 0x7f;
    var negative = good.slice(0, null);
    negative[2] = 0xff;
    return VaultFile.parse([]b) == null
        && VaultFile.parse(good.slice(0, good.size() - 1)) == null
        && VaultFile.parse(oldVersion) == null
        && VaultFile.parse(tooExpensive) == null
        && VaultFile.parse(negative) == null;
}

(:test)
function textOfEveryLengthSurvives(logger as Test.Logger) as Boolean {
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    var salt = VaultTests.hex(VaultTests.SALT);
    var lengths = [0, 1, 15, 16, 17, 249, 250] as Array<Number>;
    for (var i = 0; i < lengths.size(); i++) {
        var value = "";
        for (var c = 0; c < lengths[i]; c++) {
            value += (33 + c % 94).toChar().toString();
        }
        var text = VaultTests.buffer(value);
        var file = VaultFile.seal(0, 1, salt, keys, text.bytes, text.length, null);
        if (file.bytes().size() != VaultFile.TOTAL_BYTES || !VaultTests.reads(file, keys, value)) {
            logger.error("failed for length " + lengths[i]);
            return false;
        }
    }
    return true;
}

(:test)
function sameTextNeverLooksTheSame(logger as Test.Logger) as Boolean {
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    var salt = VaultTests.hex(VaultTests.SALT);
    var text = VaultTests.buffer(VaultTests.TEXT);
    var a = VaultFile.seal(0, 1, salt, keys, text.bytes, text.length, null);
    var b = VaultFile.seal(0, 1, salt, keys, text.bytes, text.length, null);
    return !VaultCrypto.equal(a.bytes(), b.bytes());
}

// Uses the real storage and puts back what was there before.
(:test)
function storageKeepsAndErasesTheVault(logger as Test.Logger) as Boolean {
    var before = Application.Storage.getValue(VaultFile.STORAGE_KEY);
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    var file = VaultFile.parse(VaultTests.hex(VaultTests.FILE)) as VaultFile;
    var ok = file.save() && VaultFile.exists() && VaultTests.reads(VaultFile.load(), keys, VaultTests.TEXT);
    Application.Storage.setValue(VaultFile.STORAGE_KEY, "not base64 !!");
    ok = ok && VaultFile.load() == null;
    Application.Storage.setValue(VaultFile.STORAGE_KEY, 42);
    ok = ok && VaultFile.load() == null;
    VaultFile.erase();
    ok = ok && !VaultFile.exists() && VaultFile.load() == null;
    if (before != null) {
        Application.Storage.setValue(VaultFile.STORAGE_KEY, before);
    }
    return ok;
}

(:test)
function waitingTimeGrows(logger as Test.Logger) as Boolean {
    var expected = [0, 0, 0, 0, 0, 60, 120, 240, 480, 960, 1920, 3600, 3600] as Array<Number>;
    for (var i = 0; i < expected.size(); i++) {
        if (Guard.waitSeconds(i) != expected[i]) {
            logger.error(i + " failures: " + Guard.waitSeconds(i));
            return false;
        }
    }
    return Guard.waitSeconds(1000000) == 3600;
}

(:test)
function wrongCodesAreCounted(logger as Test.Logger) as Boolean {
    var before = Application.Storage.getValue(Guard.STORAGE_KEY);
    Guard.reset();
    Guard.startWaiting();
    var ok = Guard.failures() == 0;
    for (var i = 0; i < 4; i++) {
        Guard.countTry();
    }
    ok = ok && Guard.remainingSeconds() == 0;
    Guard.countTry();
    ok = ok && Guard.failures() == 5 && Guard.remainingSeconds() > 58;
    Guard.reset();
    ok = ok && Guard.remainingSeconds() == 0;
    if (before != null) {
        Application.Storage.setValue(Guard.STORAGE_KEY, before);
    }
    return ok;
}

(:test)
function simpleCodesAreRejected(logger as Test.Logger) as Boolean {
    var simple = ["11111111", "12121212", "12312312", "12345678", "98765432", "78901234", "32109876"] as Array<String>;
    var fine = ["72940183", "12345679", "20481024"] as Array<String>;
    for (var i = 0; i < simple.size(); i++) {
        if (!CodeRules.isTooSimple(VaultTests.ascii(simple[i]))) {
            logger.error("accepted " + simple[i]);
            return false;
        }
    }
    for (var i = 0; i < fine.size(); i++) {
        if (CodeRules.isTooSimple(VaultTests.ascii(fine[i]))) {
            logger.error("rejected " + fine[i]);
            return false;
        }
    }
    return true;
}

(:test)
function lockingWipesMemory(logger as Test.Logger) as Boolean {
    var keys = VaultCrypto.splitSeed(VaultTests.hex(VaultTests.SEED));
    Session.text.copyFrom(VaultTests.buffer("secret"));
    Session.draft.copyFrom(VaultTests.buffer("draft"));
    Session.setFirstCode(VaultTests.ascii(VaultTests.CODE));
    Session.unlocked(keys, VaultFile.parse(VaultTests.hex(VaultTests.FILE)) as VaultFile);
    var code = Session.firstCode as ByteArray;
    Session.lock();
    var zero = new [VaultCrypto.TEXT_MAX]b;
    return VaultCrypto.equal(Session.text.bytes, zero) && VaultCrypto.equal(Session.draft.bytes, zero)
        && VaultCrypto.equal(keys[0], new [32]b) && VaultCrypto.equal(keys[1], new [32]b)
        && VaultCrypto.equal(code, new [10]b) && Session.keys == null && Session.text.length == 0;
}
