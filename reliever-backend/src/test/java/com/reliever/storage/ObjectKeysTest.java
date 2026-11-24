package com.reliever.storage;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ObjectKeysTest {

    @Test
    void workerProfilePhotoUsesSanitizedNameAndPrefix() {
        String key = ObjectKeys.workerProfilePhoto("user-1", "My Photo!.jpg");
        assertTrue(key.startsWith("workers/user-1/profile/"));
        assertTrue(key.endsWith("-My_Photo_.jpg"));
    }

    @Test
    void workerAadhaarStripsPathAndBlankBecomesFile() {
        String keyed = ObjectKeys.workerAadhaar("abc", "C:\\tmp\\docs\\aadhaar.pdf");
        assertTrue(keyed.startsWith("workers/abc/kyc/aadhaar/"));
        assertTrue(keyed.endsWith("-aadhaar.pdf"));

        String blank = ObjectKeys.workerAadhaar("abc", "   ");
        assertTrue(blank.endsWith("-file"));

        String nil = ObjectKeys.workerAadhaar("abc", null);
        assertTrue(nil.endsWith("-file"));
    }

    @Test
    void keysAreUniqueAcrossCalls() {
        String a = ObjectKeys.workerProfilePhoto("u", "x.png");
        String b = ObjectKeys.workerProfilePhoto("u", "x.png");
        assertTrue(!a.equals(b));
        assertEquals(
                a.substring(0, a.lastIndexOf('/') + 1),
                b.substring(0, b.lastIndexOf('/') + 1)
        );
    }
}
