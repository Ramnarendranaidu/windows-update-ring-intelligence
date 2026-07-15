# Shared Windows release table, populated once at module import time and
# consumed by Get-WindowsRelease and New-WindowsUpdateRingReport. Keeping a
# single source of truth here means ring deferral math and release-name
# resolution can never drift out of sync with each other.
#
# ReleaseDate = the date this build/version reached general availability.
# EOL.HomePro / EOL.EntEdu = end-of-servicing date per edition family.
#
# Update this table when a new annual feature update or enablement package ships.
$script:WindowsReleaseTable = [ordered]@{
    "19041" = @{ Release = "Windows 10 2004"; MajorOS = "Windows 10"; Branch = "2004";  ReleaseDate = "2020-05-27"; EOL = @{ HomePro = "2021-12-14"; EntEdu = "2021-12-14" } }
    "19042" = @{ Release = "Windows 10 20H2"; MajorOS = "Windows 10"; Branch = "20H2";  ReleaseDate = "2020-10-20"; EOL = @{ HomePro = "2022-05-10"; EntEdu = "2023-05-09" } }
    "19043" = @{ Release = "Windows 10 21H1"; MajorOS = "Windows 10"; Branch = "21H1";  ReleaseDate = "2021-05-18"; EOL = @{ HomePro = "2022-12-13"; EntEdu = "2022-12-13" } }
    "19044" = @{ Release = "Windows 10 21H2"; MajorOS = "Windows 10"; Branch = "21H2";  ReleaseDate = "2021-11-16"; EOL = @{ HomePro = "2023-06-13"; EntEdu = "2024-06-11" } }
    "19045" = @{ Release = "Windows 10 22H2"; MajorOS = "Windows 10"; Branch = "22H2";  ReleaseDate = "2022-10-18"; EOL = @{ HomePro = "2025-10-14"; EntEdu = "2025-10-14" } }
    "22000" = @{ Release = "Windows 11 21H2"; MajorOS = "Windows 11"; Branch = "21H2";  ReleaseDate = "2021-10-04"; EOL = @{ HomePro = "2023-10-10"; EntEdu = "2024-10-08" } }
    "22621" = @{ Release = "Windows 11 22H2"; MajorOS = "Windows 11"; Branch = "22H2";  ReleaseDate = "2022-09-20"; EOL = @{ HomePro = "2024-10-08"; EntEdu = "2025-10-14" } }
    "22631" = @{ Release = "Windows 11 23H2"; MajorOS = "Windows 11"; Branch = "23H2";  ReleaseDate = "2023-10-31"; EOL = @{ HomePro = "2025-11-11"; EntEdu = "2026-11-10" } }
    "26100" = @{ Release = "Windows 11 24H2"; MajorOS = "Windows 11"; Branch = "24H2/25H2 (shared)"; ReleaseDate = "2024-10-01"; EOL = @{ HomePro = "2026-10-13"; EntEdu = "2027-10-12" } }
    "26200" = @{ Release = "Windows 11 25H2"; MajorOS = "Windows 11"; Branch = "24H2/25H2 (shared)"; ReleaseDate = "2025-09-30"; EOL = @{ HomePro = "2027-10-12"; EntEdu = "2028-10-10" } }
}
