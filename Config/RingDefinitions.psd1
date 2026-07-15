@{
    # Default Windows Update deployment ring model, patterned after Windows
    # Update for Business / Intune feature & quality deferral semantics.
    # FeatureDeferralDays / QualityDeferralDays mirror the WUfB policy knobs
    # (DeferFeatureUpdatesPeriodInDays / DeferQualityUpdatesPeriodInDays).
    # TargetPercentage is the intended share of the fleet in that ring —
    # useful for drift reporting (e.g. "Broad is 71% of devices, target 60%").
    #
    # Override this file, or pass your own path to Get-RingDefinition -Path,
    # to match your org's actual ring names and deferral policy.
    Rings = @(
        @{
            Name                = "Pilot"
            Description         = "Canary ring. IT/early-adopter devices on the latest release with no deferral, used to catch issues before broader rollout."
            FeatureDeferralDays = 0
            QualityDeferralDays = 0
            TargetPercentage    = 5
        }
        @{
            Name                = "Fast"
            Description         = "Early broad ring. Short deferral to catch fleet-wide issues after Pilot signs off, before the majority of users update."
            FeatureDeferralDays = 30
            QualityDeferralDays = 7
            TargetPercentage    = 15
        }
        @{
            Name                = "Broad"
            Description         = "Majority of the fleet. Standard deferral window balancing currency with stability."
            FeatureDeferralDays = 60
            QualityDeferralDays = 14
            TargetPercentage    = 60
        }
        @{
            Name                = "Critical"
            Description         = "Change-sensitive / regulated devices (kiosks, line-of-business, execs). Maximum safe deferral, updates only after Broad has proven stable."
            FeatureDeferralDays = 120
            QualityDeferralDays = 21
            TargetPercentage    = 20
        }
    )
}
