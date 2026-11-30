# Data

This project uses public-use files from the **National Health and Nutrition Examination Survey (NHANES), August 2021 – August 2023**, produced by the CDC National Center for Health Statistics (NCHS).

The data files are **not stored in this repository**. The SAS program downloads them directly from the CDC website (Step 1).

## Files

| File | Description | Documentation |
|---|---|---|
| `DEMO_L.xpt` | Demographic variables and sample weights | [DEMO_L](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/DEMO_L.htm) |
| `DIQ_L.xpt` | Diabetes questionnaire | [DIQ_L](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/DIQ_L.htm) |
| `GHB_L.xpt` | Glycohemoglobin (HbA1c) | [GHB_L](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/GHB_L.htm) |
| `BMX_L.xpt` | Body measures | [BMX_L](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/BMX_L.htm) |

## Manual download

If your SAS environment cannot reach the internet, download the files in a browser:

```
https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/DEMO_L.xpt
https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/DIQ_L.xpt
https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/GHB_L.xpt
https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/BMX_L.xpt
```

Upload them to `NHANES_Diabetes/data_raw` in SAS Studio and skip Step 1 of the program.

If a link no longer works, find the files on the [NHANES data page](https://wwwn.cdc.gov/nchs/nhanes/search/datapage.aspx) under the 2021–2023 cycle.

## Analytic guidance

- [NHANES August 2021 – August 2023 overview and analytic guidelines](https://wwwn.cdc.gov/nchs/nhanes/ContinuousNhanes/OverviewBrief.aspx?Cycle=2021-2023)
- [Release notes](https://wwwn.cdc.gov/nchs/nhanes/ContinuousNhanes/releasenotes.aspx?Cycle=2021-2023)
