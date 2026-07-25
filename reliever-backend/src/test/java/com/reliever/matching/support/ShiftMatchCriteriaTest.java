package com.reliever.matching.support;

import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.BusinessType;
import com.reliever.business.domain.Business;
import com.reliever.shift.domain.Shift;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerGender;
import com.reliever.worker.domain.WorkerProfile;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class ShiftMatchCriteriaTest {

    @Test
    void matchesWhenWithinRadiusAndAvailable() {
        WorkerProfile profile = mock(WorkerProfile.class);
        when(profile.getAvailabilityStatus()).thenReturn(AvailabilityStatus.AVAILABLE);
        when(profile.getPreferredCategories()).thenReturn("PHARMACY");
        when(profile.getGender()).thenReturn(WorkerGender.FEMALE);
        when(profile.getSkills()).thenReturn("billing, inventory");
        when(profile.getLatitude()).thenReturn(12.97);
        when(profile.getLongitude()).thenReturn(77.59);
        when(profile.getWorkRadiusKm()).thenReturn(5);

        Business business = mock(Business.class);
        when(business.getBusinessType()).thenReturn(BusinessType.PHARMACY);
        when(business.getLatitude()).thenReturn(12.98);
        when(business.getLongitude()).thenReturn(77.60);

        Shift shift = mock(Shift.class);
        when(shift.isUrgent()).thenReturn(false);
        when(shift.getGenderPreference()).thenReturn(GenderPreference.ANY);
        when(shift.getSkillsRequired()).thenReturn("billing");

        assertTrue(ShiftMatchCriteria.matchesForNotify(profile, business, shift));
    }

    @Test
    void rejectsUnavailableWorker() {
        WorkerProfile profile = mock(WorkerProfile.class);
        when(profile.getAvailabilityStatus()).thenReturn(AvailabilityStatus.UNAVAILABLE);
        when(profile.getPreferredCategories()).thenReturn("PHARMACY");
        when(profile.getGender()).thenReturn(WorkerGender.FEMALE);
        when(profile.getSkills()).thenReturn("billing");
        when(profile.getLatitude()).thenReturn(12.97);
        when(profile.getLongitude()).thenReturn(77.59);
        when(profile.getWorkRadiusKm()).thenReturn(5);

        Business business = mock(Business.class);
        when(business.getBusinessType()).thenReturn(BusinessType.PHARMACY);
        when(business.getLatitude()).thenReturn(12.98);
        when(business.getLongitude()).thenReturn(77.60);

        Shift shift = mock(Shift.class);
        when(shift.isUrgent()).thenReturn(false);
        when(shift.getGenderPreference()).thenReturn(GenderPreference.ANY);
        when(shift.getSkillsRequired()).thenReturn(null);

        assertFalse(ShiftMatchCriteria.matchesForNotify(profile, business, shift));
    }
}
