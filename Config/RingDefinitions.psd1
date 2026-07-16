@{
    # Default Windows Autopatch deployment ring model. These four ring names
    # and their default deferral values (Test 0/0, First 0/1, Fast 0/6,
    # Broad 0/9 — Feature/Quality days) match what Windows Autopatch actually
    # provisions in Intune out of the box: Tenant administration > Windows
    # Autopatch > Autopatch groups, then Devices > Windows updates > Update rings.
    #
    # FeatureDeferralDays / QualityDeferralDays mirror the WUfB policy knobs
    # (DeferFeatureUpdatesPeriodInDays / DeferQualityUpdatesPeriodInDays) shown
    # on the "Update rings" tab. DriverDeferralDays / DriverApprovalMethod
    # mirror the "Driver updates" tab. TargetPercentage is the intended share
    # of the fleet in that ring, per Microsoft's default rollout weighting —
    # useful for drift reporting (e.g. "Broad is 71% of devices, target 90%").
    #
    # Most orgs customize this once live — tighter feature deferral on Broad,
    # a dedicated Zero-Day/expedite ring, or an executive/VIP ring that's held
    # back the longest. Override this file, or pass your own path to
    # Get-RingDefinition -Path, to match your org's actual ring names and
    # deferral policy without touching module code.
    Rings = @(
        @{
            Name                 = "Test"
            Description          = "IT/admin canary devices. Immediate updates, zero deferral, used to catch blocking issues before any other ring sees the release."
            FeatureDeferralDays  = 0
            QualityDeferralDays  = 0
            DriverDeferralDays   = 0
            DriverApprovalMethod = "Manual"
            TargetPercentage     = 1
        }
        @{
            Name                 = "First"
            Description          = "Small representative slice of the fleet, updated shortly after Test signs off."
            FeatureDeferralDays  = 0
            QualityDeferralDays  = 1
            DriverDeferralDays   = 1
            DriverApprovalMethod = "Automatic"
            TargetPercentage     = 1
        }
        @{
            Name                 = "Fast"
            Description          = "Early-broad ring. Confirms fleet-wide health signals before the majority of devices update."
            FeatureDeferralDays  = 0
            QualityDeferralDays  = 6
            DriverDeferralDays   = 6
            DriverApprovalMethod = "Automatic"
            TargetPercentage     = 9
        }
        @{
            Name                 = "Broad"
            Description          = "The majority of the fleet. Standard deferral, applied once Test/First/Fast show no regressions."
            FeatureDeferralDays  = 0
            QualityDeferralDays  = 9
            DriverDeferralDays   = 9
            DriverApprovalMethod = "Automatic"
            TargetPercentage     = 89
        }

        # --- Example custom rings, commonly added on top of the four Autopatch
        # --- defaults above. Delete or rename these to match your own org.
        @{
            Name                 = "ZeroDay"
            Description          = "Expedited out-of-band ring for critical/zero-day quality updates only, bypassing normal deferral when Microsoft flags an active exploit."
            FeatureDeferralDays  = 2
            QualityDeferralDays  = 1
            DriverDeferralDays   = 1
            DriverApprovalMethod = "Automatic"
            TargetPercentage     = 0
        }
        @{
            Name                 = "VIP"
            Description          = "Executive / change-sensitive devices. Held back the longest, deployed only after Broad has proven stable."
            FeatureDeferralDays  = 30
            QualityDeferralDays  = 14
            DriverDeferralDays   = 14
            DriverApprovalMethod = "Manual"
            TargetPercentage     = 0
        }
    )
}
