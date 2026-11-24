package com.reliever.matching.support;

import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.BusinessType;
import com.reliever.business.domain.Business;
import com.reliever.shift.domain.Shift;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerGender;
import com.reliever.worker.domain.WorkerProfile;
import org.junit.jupiter.api.Test;

import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class ShiftMatchCriteriaTest {

    @Test
    void matchesWhenWithinRadiusAndAvailable() {
        assertTrue(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.AVAILABLE, "PHARMACY", WorkerGender.FEMALE, "billing, inventory", 12.97, 77.59, 5),
                business(BusinessType.PHARMACY, 12.98, 77.60),
                shift(false, GenderPreference.ANY, "billing")
        ));
    }

    @Test
    void rejectsUnavailableWorker() {
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.UNAVAILABLE, "PHARMACY", WorkerGender.FEMALE, "billing", 12.97, 77.59, 5),
                business(BusinessType.PHARMACY, 12.98, 77.60),
                shift(false, GenderPreference.ANY, null)
        ));
    }

    @Test
    void rejectsWrongCategoryAndGenderAndSkills() {
        WorkerProfile profile = profile(
                AvailabilityStatus.AVAILABLE,
                "RESTAURANT",
                WorkerGender.MALE,
                "cooking",
                12.97,
                77.59,
                5
        );
        Business pharmacy = business(BusinessType.PHARMACY, 12.98, 77.60);
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile,
                pharmacy,
                shift(false, GenderPreference.ANY, null)
        ));

        WorkerProfile female = profile(
                AvailabilityStatus.AVAILABLE,
                "PHARMACY",
                WorkerGender.FEMALE,
                "billing",
                12.97,
                77.59,
                5
        );
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                female,
                pharmacy,
                shift(false, GenderPreference.MALE, "billing")
        ));
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                female,
                pharmacy,
                shift(false, GenderPreference.ANY, "inventory")
        ));
    }

    @Test
    void rejectsMissingCoordinatesOrOutsideRadius() {
        Business pharmacy = business(BusinessType.PHARMACY, 12.98, 77.60);
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.AVAILABLE, "PHARMACY", WorkerGender.FEMALE, "billing", null, null, 5),
                pharmacy,
                shift(false, GenderPreference.ANY, null)
        ));
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.AVAILABLE, "PHARMACY", WorkerGender.FEMALE, "billing", 13.20, 77.60, 1),
                pharmacy,
                shift(false, GenderPreference.ANY, null)
        ));
    }

    @Test
    void nullArgsNeverMatch() {
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                null,
                business(BusinessType.PHARMACY, 1.0, 1.0),
                shift(false, GenderPreference.ANY, null)
        ));
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.AVAILABLE, "", WorkerGender.FEMALE, "", 1.0, 1.0, 5),
                null,
                shift(false, GenderPreference.ANY, null)
        ));
        assertFalse(ShiftMatchCriteria.matchesForNotify(
                profile(AvailabilityStatus.AVAILABLE, "", WorkerGender.FEMALE, "", 1.0, 1.0, 5),
                business(BusinessType.PHARMACY, 1.0, 1.0),
                null
        ));
    }

    @Test
    void genderAndAvailabilityHelpers() {
        assertTrue(ShiftMatchCriteria.genderAllows(GenderPreference.ANY, null));
        assertTrue(ShiftMatchCriteria.genderAllows(GenderPreference.FEMALE, WorkerGender.FEMALE));
        assertFalse(ShiftMatchCriteria.genderAllows(GenderPreference.FEMALE, WorkerGender.UNSPECIFIED));
        assertFalse(ShiftMatchCriteria.availabilityAllows(null, false));
        assertTrue(ShiftMatchCriteria.availabilityAllows(AvailabilityStatus.AVAILABLE_NOW, true));
    }

    @Test
    void skillsOverlapAndDecodeCategories() {
        assertTrue(ShiftMatchCriteria.skillsOverlap("billing", null));
        assertTrue(ShiftMatchCriteria.skillsOverlap("pos billing", "billing"));
        assertFalse(ShiftMatchCriteria.skillsOverlap("", "billing"));
        assertEquals(
                Set.of(BusinessType.PHARMACY, BusinessType.GROCERY),
                ShiftMatchCriteria.decodeCategories("pharmacy, grocery, nope")
        );
        assertTrue(ShiftMatchCriteria.decodeCategories(" ").isEmpty());
    }

    @Test
    void distanceKmNullWhenCoordsMissingAndRoundsNearby() {
        assertNull(ShiftMatchCriteria.distanceKm(null, 1.0, 1.0, 1.0));
        Double km = ShiftMatchCriteria.distanceKm(12.97, 77.59, 12.98, 77.60);
        assertTrue(km != null && km > 0 && km < 5);
    }

    private static WorkerProfile profile(
            AvailabilityStatus status,
            String categories,
            WorkerGender gender,
            String skills,
            Double lat,
            Double lng,
            int radiusKm
    ) {
        WorkerProfile profile = mock(WorkerProfile.class);
        when(profile.getAvailabilityStatus()).thenReturn(status);
        when(profile.getPreferredCategories()).thenReturn(categories);
        when(profile.getGender()).thenReturn(gender);
        when(profile.getSkills()).thenReturn(skills);
        when(profile.getLatitude()).thenReturn(lat);
        when(profile.getLongitude()).thenReturn(lng);
        when(profile.getWorkRadiusKm()).thenReturn(radiusKm);
        return profile;
    }

    private static Business business(BusinessType type, Double lat, Double lng) {
        Business business = mock(Business.class);
        when(business.getBusinessType()).thenReturn(type);
        when(business.getLatitude()).thenReturn(lat);
        when(business.getLongitude()).thenReturn(lng);
        return business;
    }

    private static Shift shift(boolean urgent, GenderPreference gender, String skills) {
        Shift shift = mock(Shift.class);
        when(shift.isUrgent()).thenReturn(urgent);
        when(shift.getGenderPreference()).thenReturn(gender);
        when(shift.getSkillsRequired()).thenReturn(skills);
        return shift;
    }
}
