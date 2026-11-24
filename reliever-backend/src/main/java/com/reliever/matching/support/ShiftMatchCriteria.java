package com.reliever.matching.support;

import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.HomeServiceType;
import com.reliever.common.domain.BusinessType;
import com.reliever.business.domain.Business;
import com.reliever.home.domain.HomeProfile;
import com.reliever.shift.domain.Shift;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerGender;
import com.reliever.worker.domain.WorkerProfile;

import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

/**
 * Shared shift↔worker matching used by job browse and FCM notify-on-post.
 */
public final class ShiftMatchCriteria {

    private ShiftMatchCriteria() {
    }

    public static boolean matchesForNotify(WorkerProfile profile, Business business, Shift shift) {
        if (profile == null || business == null || shift == null) {
            return false;
        }
        if (!availabilityAllows(profile.getAvailabilityStatus(), shift.isUrgent())) {
            return false;
        }
        Set<BusinessType> preferred = decodeCategories(profile.getPreferredCategories());
        if (!preferred.isEmpty() && !preferred.contains(business.getBusinessType())) {
            return false;
        }
        if (!genderAllows(shift.getGenderPreference(), profile.getGender())) {
            return false;
        }
        if (!skillsOverlap(profile.getSkills(), shift.getSkillsRequired())) {
            return false;
        }
        Double distance = distanceKm(
                profile.getLatitude(),
                profile.getLongitude(),
                business.getLatitude(),
                business.getLongitude()
        );
        // Notify only when both sides have coordinates and worker is in radius.
        if (distance == null || distance > profile.getWorkRadiusKm()) {
            return false;
        }
        return true;
    }

    public static boolean genderAllows(GenderPreference preference, WorkerGender gender) {
        if (preference == null || preference == GenderPreference.ANY) {
            return true;
        }
        if (gender == null || gender == WorkerGender.UNSPECIFIED || gender == WorkerGender.OTHER) {
            return false;
        }
        return preference.name().equals(gender.name());
    }

    public static boolean availabilityAllows(AvailabilityStatus status, boolean urgent) {
        if (status == null || status == AvailabilityStatus.UNAVAILABLE) {
            return false;
        }
        if (urgent) {
            return status == AvailabilityStatus.AVAILABLE
                    || status == AvailabilityStatus.AVAILABLE_NOW;
        }
        return status == AvailabilityStatus.AVAILABLE
                || status == AvailabilityStatus.AVAILABLE_NOW;
    }

    /**
     * If the shift lists skills, require at least one overlapping token with the worker.
     * Empty/blank required skills → pass.
     */
    public static boolean skillsOverlap(String workerSkills, String skillsRequired) {
        if (skillsRequired == null || skillsRequired.isBlank()) {
            return true;
        }
        if (workerSkills == null || workerSkills.isBlank()) {
            return false;
        }
        Set<String> workerTokens = tokenize(workerSkills);
        Set<String> requiredTokens = tokenize(skillsRequired);
        if (requiredTokens.isEmpty()) {
            return true;
        }
        for (String required : requiredTokens) {
            for (String worker : workerTokens) {
                if (worker.contains(required) || required.contains(worker)) {
                    return true;
                }
            }
        }
        return false;
    }

    public static Set<BusinessType> decodeCategories(String raw) {
        if (raw == null || raw.isBlank()) {
            return Set.of();
        }
        Set<BusinessType> result = new HashSet<>();
        for (String part : raw.split(",")) {
            String value = part.trim().toUpperCase(Locale.ROOT);
            if (value.isEmpty()) {
                continue;
            }
            try {
                result.add(BusinessType.valueOf(value));
            } catch (IllegalArgumentException ignored) {
                // skip unknown
            }
        }
        return result;
    }

    public static Set<HomeServiceType> decodeHomeCategories(String raw) {
        if (raw == null || raw.isBlank()) {
            return Set.of();
        }
        Set<HomeServiceType> result = new HashSet<>();
        for (String part : raw.split(",")) {
            String value = part.trim().toUpperCase(Locale.ROOT);
            if (value.isEmpty()) {
                continue;
            }
            try {
                result.add(HomeServiceType.valueOf(value));
            } catch (IllegalArgumentException ignored) {
                // skip unknown
            }
        }
        return result;
    }

    public static boolean matchesForHomeNotify(WorkerProfile profile, HomeProfile home, Shift shift) {
        if (profile == null || home == null || shift == null || shift.getHomeServiceType() == null) {
            return false;
        }
        if (!availabilityAllows(profile.getAvailabilityStatus(), shift.isUrgent())) {
            return false;
        }
        Set<HomeServiceType> preferred = decodeHomeCategories(profile.getPreferredHomeCategories());
        if (preferred.isEmpty() || !preferred.contains(shift.getHomeServiceType())) {
            return false;
        }
        if (!genderAllows(shift.getGenderPreference(), profile.getGender())) {
            return false;
        }
        Double distance = distanceKm(
                profile.getLatitude(),
                profile.getLongitude(),
                home.getLatitude(),
                home.getLongitude()
        );
        return distance != null && distance <= profile.getWorkRadiusKm();
    }

    /** Haversine distance in km; null if any coordinate missing. */
    public static Double distanceKm(Double lat1, Double lon1, Double lat2, Double lon2) {
        if (lat1 == null || lon1 == null || lat2 == null || lon2 == null) {
            return null;
        }
        double earthRadiusKm = 6371.0;
        double dLat = Math.toRadians(lat2 - lat1);
        double dLon = Math.toRadians(lon2 - lon1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLon / 2) * Math.sin(dLon / 2);
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return Math.round(earthRadiusKm * c * 10.0) / 10.0;
    }

    private static Set<String> tokenize(String value) {
        Set<String> tokens = new HashSet<>();
        for (String part : value.toLowerCase(Locale.ROOT).split("[\\s,;/|]+")) {
            String token = part.trim();
            if (token.length() >= 2) {
                tokens.add(token);
            }
        }
        return tokens;
    }
}
