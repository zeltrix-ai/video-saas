# Rollback target

The rollback target is the repository and database state after prerequisite-regression repairs and before F48 implementation. Restore `baseline/clip_saas-pre-f48.sql`, remove only the F48 phase-11 migration/schema/service/API/UI/test additions, and retain the F40 in-process PyAV probe repair plus the F41 evidence-index/exit-code corrections. Existing F45/F58/F37-core behavior and D020/D021 remain intact.

Database snapshot SHA-256: `5F3B8B90DA4AEA62961C78B91E2660360C46BCD565758D12B405FC3EF1163716`.
