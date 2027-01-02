import Toybox.Application;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.Test;

// Run with a test build, see HOW-TO-RUN.md. The expected values come from
// tools/make-test-vectors.mjs, which does not share any code with the app.
(:test)
module VaultTests {

    const REAL_SEED = "75e0c5b9e9e27c411e84161dfe0773129cfebe226e2ac5fe2aca283799c9e131";
    const DECOY_SEED = "8a58c303358d242d84cc8c48d4d38d084eec163469830e2f9e005d08c8920bcf";
    const FILE_SHA256 = "82cb4bbdeb584c04e2e1718a0c1756b63b5a318f035db13f232012568e8c76f5";
    const DEVICE = "ac915d426451c88e8ea691fa412f9af9c21b4d12";
    const REAL_CODE = "7294018365";
    const DECOY_CODE = "blue7";
    const SALT = "000102030405060708090a0b0c0d0e0f";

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

    function realKeys() as Array<ByteArray> {
        return VaultCrypto.splitSeed(hex(REAL_SEED));
    }

    function decoyKeys() as Array<ByteArray> {
        return VaultCrypto.splitSeed(hex(DECOY_SEED));
    }

    // The same vault that tools/make-test-vectors.mjs builds.
    function sampleFile() as VaultFile {
        var real = new Entries();
        real.hasDecoy = true;
        real.add(ascii("Passwords"), ascii("Correct Horse 9!"));
        var bank = ascii("DE00 1234");
        bank.add(Cells.GAP);
        real.add(ascii("Bank account"), bank);
        var decoy = new Entries();
        decoy.add(ascii("Note"), ascii("Buy milk"));

        var file = VaultFile.create(1, 3, hex(SALT));
        file.seal(0, realKeys(), real.pack(), hex("f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff"));
        file.seal(1, decoyKeys(), decoy.pack(), hex("e0e1e2e3e4e5e6e7e8e9eaebecedeeef"));
        return file;
    }

    // Storage as it was before a test, so a vault in the simulator survives.
    const KEYS = [VaultFile.STORAGE_KEY, Guard.STORAGE_KEY, Settings.AUTO_LOCK_KEY, Settings.SELF_ERASE_KEY] as Array<String>;

    function backUp() as Array {
        var values = [];
        for (var i = 0; i < KEYS.size(); i++) {
            values.add(Application.Storage.getValue(KEYS[i]));
        }
        return values;
    }

    function restore(values as Array) as Void {
        for (var i = 0; i < KEYS.size(); i++) {
            if (values[i] == null) {
                Application.Storage.deleteValue(KEYS[i]);
            } else {
                Application.Storage.setValue(KEYS[i], values[i] as Application.Storage.ValueType);
            }
        }
    }
}

// RFC 4231, test case 2.
(:test)
function hmacMatchesRfc(logger as Test.Logger) as Boolean {
    var tag = VaultCrypto.hmac(VaultTests.ascii("Jefe"), VaultTests.ascii("what do ya want for nothing?"));
    return VaultCrypto.equal(tag, VaultTests.hex("5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"));
}

(:test)
function keysMatchIndependentImplementation(logger as Test.Logger) as Boolean {
    var salt = VaultTests.hex(VaultTests.SALT);
    return VaultCrypto.equal(VaultTests.seedFor(VaultTests.REAL_CODE, VaultTests.DEVICE, salt, 3), VaultTests.hex(VaultTests.REAL_SEED))
        && VaultCrypto.equal(VaultTests.seedFor(VaultTests.DECOY_CODE, VaultTests.DEVICE, salt, 3), VaultTests.hex(VaultTests.DECOY_SEED));
}

(:test)
function fileMatchesIndependentImplementation(logger as Test.Logger) as Boolean {
    var bytes = VaultTests.sampleFile().bytes();
    var hash = new Cryptography.Hash({ :algorithm => Cryptography.HASH_SHA256 });
    hash.update(bytes);
    return bytes.size() == VaultFile.TOTAL_BYTES && VaultCrypto.equal(hash.digest(), VaultTests.hex(VaultTests.FILE_SHA256));
}

(:test)
function eachCodeOpensOnlyItsOwnEntries(logger as Test.Logger) as Boolean {
    var file = VaultFile.parse(VaultTests.sampleFile().bytes()) as VaultFile;
    if (file.open(1, VaultTests.realKeys()) != null || file.open(0, VaultTests.decoyKeys()) != null) {
        return false;
    }
    var real = Entries.unpack(file.open(0, VaultTests.realKeys()) as ByteArray);
    var decoy = Entries.unpack(file.open(1, VaultTests.decoyKeys()) as ByteArray);
    return real.hasDecoy && real.size() == 2
        && VaultCrypto.equal(real.name(0), VaultTests.ascii("Passwords"))
        && VaultCrypto.equal(real.text(0), VaultTests.ascii("Correct Horse 9!"))
        && real.text(1)[9] == Cells.GAP
        && !decoy.hasDecoy && decoy.size() == 1
        && VaultCrypto.equal(decoy.text(0), VaultTests.ascii("Buy milk"));
}

(:test)
function wrongCodeDeviceSaltOrCostFails(logger as Test.Logger) as Boolean {
    var file = VaultTests.sampleFile();
    var salt = VaultTests.hex(VaultTests.SALT);
    var seeds = [
        VaultTests.seedFor("7294018366", VaultTests.DEVICE, salt, 3),
        VaultTests.seedFor(VaultTests.REAL_CODE, "bc915d426451c88e8ea691fa412f9af9c21b4d12", salt, 3),
        VaultTests.seedFor(VaultTests.REAL_CODE, null, salt, 3),
        VaultTests.seedFor(VaultTests.REAL_CODE, VaultTests.DEVICE, VaultTests.hex("100102030405060708090a0b0c0d0e0f"), 3),
        VaultTests.seedFor(VaultTests.REAL_CODE, VaultTests.DEVICE, salt, 2)
    ] as Array<ByteArray>;
    for (var i = 0; i < seeds.size(); i++) {
        var keys = VaultCrypto.splitSeed(seeds[i]);
        if (file.open(0, keys) != null || file.open(1, keys) != null) {
            logger.error("opened with wrong input " + i);
            return false;
        }
    }
    return true;
}

// Flips one bit in every byte of the header, the IV and the tag, and in every
// 16th byte of the ciphertext.
(:test)
function damageIsDetected(logger as Test.Logger) as Boolean {
    var keys = VaultTests.realKeys();
    var bytes = VaultTests.sampleFile().bytes();
    var ciphertext = VaultFile.HEADER_BYTES + VaultCrypto.IV_BYTES;
    var tag = ciphertext + Entries.FRAME_BYTES;
    var end = tag + VaultCrypto.TAG_BYTES;
    for (var i = 0; i < end; i += (i >= ciphertext && i < tag) ? 16 : 1) {
        bytes[i] = bytes[i] ^ 1;
        var file = VaultFile.parse(bytes);
        if (file != null && file.open(0, keys) != null) {
            logger.error("change not detected in byte " + i);
            return false;
        }
        bytes[i] = bytes[i] ^ 1;
    }
    return (VaultFile.parse(bytes) as VaultFile).open(0, keys) != null;
}

(:test)
function slotsCannotBeSwapped(logger as Test.Logger) as Boolean {
    var bytes = VaultTests.sampleFile().bytes();
    var middle = VaultFile.HEADER_BYTES + VaultFile.SLOT_BYTES;
    var swapped = bytes.slice(0, VaultFile.HEADER_BYTES);
    swapped.addAll(bytes.slice(middle, null));
    swapped.addAll(bytes.slice(VaultFile.HEADER_BYTES, middle));
    var file = VaultFile.parse(swapped) as VaultFile;
    return file.open(1, VaultTests.realKeys()) == null && file.open(0, VaultTests.decoyKeys()) == null;
}

(:test)
function brokenFilesAreRejected(logger as Test.Logger) as Boolean {
    var good = VaultTests.sampleFile().bytes();
    var oldVersion = good.slice(0, null);
    oldVersion[0] = 2;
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

// The unused slot must look like an encrypted one: both have a byte average
// close to 127.5.
(:test)
function unusedSlotLooksEncrypted(logger as Test.Logger) as Boolean {
    var file = VaultFile.create(1, 3, VaultTests.hex(VaultTests.SALT));
    file.seal(0, VaultTests.realKeys(), new Entries().pack(), null);
    var bytes = file.bytes();
    for (var slot = 0; slot < 2; slot++) {
        var start = VaultFile.HEADER_BYTES + slot * VaultFile.SLOT_BYTES;
        var sum = 0;
        for (var i = start; i < start + VaultFile.SLOT_BYTES; i++) {
            sum += bytes[i];
        }
        var average = sum / VaultFile.SLOT_BYTES;
        if (average < 117 || average > 138) {
            logger.error("slot " + slot + " average " + average);
            return false;
        }
    }
    return true;
}

(:test)
function entriesSurviveAndRespectTheLimit(logger as Test.Logger) as Boolean {
    var entries = new Entries();
    var long = new [Entries.TEXT_MAX]b;
    for (var i = 0; i < long.size(); i++) {
        long[i] = 33 + i % 94;
    }
    var name = VaultTests.ascii("fourteen chars");
    var count = 0;
    while (entries.add(name.slice(0, null), long.slice(0, null))) {
        count++;
    }
    var copy = Entries.unpack(entries.pack());
    var ok = count == 7 && entries.pack().size() == Entries.FRAME_BYTES && copy.size() == 7
        && VaultCrypto.equal(copy.text(6), long) && VaultCrypto.equal(copy.name(6), name);
    copy.remove(0);
    ok = ok && copy.size() == 6 && VaultCrypto.equal(copy.text(0), long);
    ok = ok && copy.setText(0, VaultTests.ascii("x")) && copy.setName(5, VaultTests.ascii("y"));
    copy = Entries.unpack(copy.pack());
    return ok && copy.text(0).size() == 1 && copy.name(5)[0] == 0x79 && Entries.unpack(new Entries().pack()).size() == 0;
}

(:test)
function storageKeepsAndErasesTheVault(logger as Test.Logger) as Boolean {
    var before = VaultTests.backUp();
    Settings.setSelfErase(true);
    Guard.countTry();
    var ok = VaultTests.sampleFile().save() && VaultFile.exists();
    var file = VaultFile.load();
    ok = ok && file != null && file.open(0, VaultTests.realKeys()) != null;
    Application.Storage.setValue(VaultFile.STORAGE_KEY, "not base64 !!");
    ok = ok && VaultFile.load() == null;
    Application.Storage.setValue(VaultFile.STORAGE_KEY, 42);
    ok = ok && VaultFile.load() == null;
    VaultFile.erase();
    ok = ok && !VaultFile.exists() && !Settings.selfErase() && Guard.failures() == 0;
    VaultTests.restore(before);
    return ok;
}

(:test)
function decoyCanBeAddedUsedAndRemoved(logger as Test.Logger) as Boolean {
    var before = VaultTests.backUp();
    Session.open(VaultTests.realKeys(), VaultFile.create(1, 3, VaultTests.hex(VaultTests.SALT)), 1, new Entries());
    Session.entries.add(VaultTests.ascii("Note"), VaultTests.ascii("real"));
    var ok = Session.save() && !Session.isUsedByOther(VaultTests.decoyKeys()) && Session.addDecoy(VaultTests.decoyKeys());
    ok = ok && Session.isUsedByOther(VaultTests.decoyKeys());

    // Open the decoy, change something, and check the real vault is untouched.
    Session.lock();
    var file = VaultFile.load() as VaultFile;
    var frame = file.open(0, VaultTests.decoyKeys());
    ok = ok && frame != null;
    if (ok) {
        Session.open(VaultTests.decoyKeys(), file, 0, Entries.unpack(frame as ByteArray));
        ok = !Session.entries.hasDecoy && Session.entries.size() == 0;
        Session.entries.add(VaultTests.ascii("Note"), VaultTests.ascii("fake"));
        ok = ok && Session.save();
    }
    Session.lock();
    file = VaultFile.load() as VaultFile;
    frame = file.open(1, VaultTests.realKeys());
    ok = ok && frame != null;
    if (ok) {
        Session.open(VaultTests.realKeys(), file, 1, Entries.unpack(frame as ByteArray));
        ok = Session.entries.hasDecoy && VaultCrypto.equal(Session.entries.text(0), VaultTests.ascii("real"));
        ok = ok && Session.removeDecoy() && !Session.isUsedByOther(VaultTests.decoyKeys());
    }
    Session.lock();
    VaultTests.restore(before);
    return ok;
}

(:test)
function decoyLooksLikeAVaultWithoutOne(logger as Test.Logger) as Boolean {
    var before = VaultTests.backUp();
    var salt = VaultTests.hex(VaultTests.SALT);
    Session.open(VaultTests.realKeys(), VaultFile.create(1, 3, salt), 1, new Entries());
    var without = Flow.settingsItems();
    var ok = Session.save() && Session.addDecoy(VaultTests.decoyKeys());
    var real = Flow.settingsItems();
    Session.lock();

    var file = VaultFile.load() as VaultFile;
    Session.open(VaultTests.decoyKeys(), file, 0, Entries.unpack(file.open(0, VaultTests.decoyKeys()) as ByteArray));
    var decoy = Flow.settingsItems();
    ok = ok && decoy.size() == without.size() && real.size() == decoy.size() + 1;
    for (var i = 0; ok && i < decoy.size(); i++) {
        var item = decoy[i] as Array;
        var other = without[i] as Array;
        if (item[0] == :decoy || item[0] != other[0] || !(item[1] as String).equals(other[1] as String)) {
            ok = false;
        }
    }
    Session.lock();
    VaultTests.restore(before);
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
    var before = VaultTests.backUp();
    Guard.reset();
    Guard.startWaiting();
    for (var i = 0; i < 4; i++) {
        Guard.countTry();
    }
    var ok = Guard.remainingSeconds() == 0 && Guard.triesLeft() == 6;
    Guard.countTry();
    ok = ok && Guard.failures() == 5 && Guard.remainingSeconds() > 58;
    for (var i = 0; i < 6; i++) {
        Guard.countTry();
    }
    ok = ok && Guard.triesLeft() == 0;
    Guard.reset();
    ok = ok && Guard.remainingSeconds() == 0 && Guard.failures() == 0;
    VaultTests.restore(before);
    return ok;
}

(:test)
function simpleCodesAreNoticed(logger as Test.Logger) as Boolean {
    var simple = ["1111", "1212", "1234", "4321", "7890", "11111111", "12121212", "12312312", "12345678", "98765432", "abcd"] as Array<String>;
    var fine = ["2580", "7294", "72940183", "12345679", "blue7"] as Array<String>;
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
function strengthIsDescribedCorrectly(logger as Test.Logger) as Boolean {
    var codes = ["2580", "72940183", "7294018365", "729401836527", "7294018365270194", "72940183652701943826",
        "blue7x", "blue7xkqpw", "729401836527019438261745"] as Array<String>;
    var expected = ["under a second", "17 minutes", "28 hours", "4 months", "3,200 years", "32 million years",
        "6 hours", "1,200 years", "320 billion years"] as Array<String>;
    for (var i = 0; i < codes.size(); i++) {
        var code = VaultTests.ascii(codes[i]);
        var text = CodeRules.describe(CodeRules.secondsToCrack(code, code.size()));
        if (!text.equals(expected[i])) {
            logger.error(codes[i] + ": " + text);
            return false;
        }
    }
    return true;
}

// 2,000 random digits: every digit should appear about 200 times.
(:test)
function randomCodesAreEven(logger as Test.Logger) as Boolean {
    var counts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;
    for (var i = 0; i < 100; i++) {
        var code = CodeRules.randomCode(20);
        for (var j = 0; j < 20; j++) {
            counts[code[j] - 0x30]++;
        }
    }
    for (var i = 0; i < 10; i++) {
        if (counts[i] < 130 || counts[i] > 270) {
            logger.error(i + " appeared " + counts[i] + " times");
            return false;
        }
    }
    return true;
}

(:test)
function lockingWipesMemory(logger as Test.Logger) as Boolean {
    var keys = VaultTests.realKeys();
    var text = VaultTests.ascii("secret");
    var entries = new Entries();
    entries.add(VaultTests.ascii("Note"), text);
    Session.open(keys, VaultTests.sampleFile(), 0, entries);
    Session.draft.load(VaultTests.ascii("draft"), Entries.TEXT_MAX);
    Session.code.add(0x31);
    var code = VaultTests.ascii(VaultTests.REAL_CODE);
    Session.setFirstCode(code);
    Session.lock();
    return VaultCrypto.equal(text, new [6]b) && VaultCrypto.equal(code, new [10]b)
        && VaultCrypto.equal(Session.draft.bytes, new [Entries.TEXT_MAX]b) && Session.code.bytes[0] == 0
        && VaultCrypto.equal(keys[0], new [32]b) && VaultCrypto.equal(keys[1], new [32]b)
        && !Session.isOpen() && Session.entries.size() == 0;
}
