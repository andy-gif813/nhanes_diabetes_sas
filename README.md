# Diabetes Prevalence and Risk Factors in US Adults (NHANES 2021–2023)

A survey-weighted analysis of diabetes in US adults using the most recent National Health and Nutrition Examination Survey (NHANES) cycle, written in **SAS**.

## Research question

What is the prevalence of diabetes among US adults aged 20 and over, and how is diabetes associated with age, sex, race/ethnicity and body mass index (BMI)?

## Key findings

- **About 1 in 7 US adults has diabetes:** weighted prevalence **13.7%** (95% CI 12.1–15.2%).
- **Age is the strongest factor.** Prevalence rises from 3.4% at ages 20–39 to 23.7% at age 60 and over. Adults aged 60+ have about **10.6 times the odds** of diabetes compared with adults aged 20–39.
- **Obesity is the second strongest factor.** Adults with obesity have **4.8 times the odds** of diabetes compared with adults of normal weight, after adjustment.
- **Crude and adjusted results tell different stories for Asian adults.** Non-Hispanic Asian adults have the **lowest crude prevalence** of any group (10.8%), yet after adjusting for age, sex and BMI their odds of diabetes are about **twice those of Non-Hispanic White adults** (OR 1.97). Asian adults tend to have lower BMI, so the crude figure hides a higher risk at any given BMI. This is consistent with clinical guidance that recommends screening Asian Americans for diabetes at a lower BMI threshold.

## Data

| File | Content | Variables used |
|---|---|---|
| `DEMO_L` | Demographics and survey design | Age, sex, race/ethnicity, exam weight, strata, PSU |
| `DIQ_L` | Diabetes questionnaire | Doctor-diagnosed diabetes (`DIQ010`) |
| `GHB_L` | Glycohemoglobin lab result | HbA1c (`LBXGH`) |
| `BMX_L` | Body measures | BMI (`BMXBMI`) |

Source: CDC / National Center for Health Statistics, NHANES August 2021 – August 2023 public-use files. The program downloads the files directly from the CDC website. See [`data/README.md`](data/README.md).

**Sample:** 11,933 NHANES participants, of whom **5,686 adults** aged 20+ with an exam weight, an HbA1c result and a BMI measurement form the analysis population (948 with diabetes).

## Methods

**Diabetes definition.** A participant has diabetes if they report a previous diagnosis from a doctor (`DIQ010 = 1`) **or** have HbA1c ≥ 6.5%. Including the HbA1c criterion captures undiagnosed diabetes. Participants who answered "no" or "borderline" (`DIQ010 = 2` or `3`) and have HbA1c < 6.5% are classified as not having diabetes. Participants who refused, did not know, or did not answer the question and have HbA1c < 6.5% have an unknown status and are excluded from the analysis population.

**Survey design.** NHANES uses a stratified, multistage cluster sample, so simple frequencies would not represent the US population and would understate standard errors. All estimates use the SURVEY procedures with:

- `WEIGHT WTMEC2YR` (exam weight)
- `STRATA SDMVSTRA` (15 masked variance strata)
- `CLUSTER SDMVPSU` (30 masked variance PSUs)

**Domain analysis.** Rows outside the analysis population are kept in the data and handled as a domain (`InAnalysis`), rather than deleted with a `WHERE` statement. Deleting rows before a survey procedure can give incorrect variance estimates.

**Models.** Weighted prevalence with 95% confidence intervals from `PROC SURVEYFREQ`. Adjusted odds ratios from a survey-weighted logistic regression (`PROC SURVEYLOGISTIC`) including age group, sex, race/ethnicity and BMI category. Model discrimination: **C statistic = 0.753**.

## Results

### Table 1. Weighted prevalence of diabetes

| Characteristic | Group | Cases (n) | Weighted prevalence, % (95% CI) |
|---|---|---:|---|
| Overall | All adults 20+ | 948 | 13.7 (12.1 – 15.2) |
| Age group | 20–39 | 52 | 3.4 (2.4 – 4.5) |
| | 40–59 | 270 | 15.0 (13.0 – 16.9) |
| | 60+ | 626 | 23.7 (20.6 – 26.8) |
| Sex | Male | 466 | 14.9 (13.3 – 16.4) |
| | Female | 482 | 12.5 (10.2 – 14.9) |
| Race/Ethnicity | Mexican American | 84 | 16.6 (10.9 – 22.3) |
| | Other Hispanic | 102 | 12.6 (7.3 – 17.9) |
| | Non-Hispanic White | 488 | 12.2 (10.3 – 14.0) |
| | Non-Hispanic Black | 156 | 21.4 (18.5 – 24.3) |
| | Non-Hispanic Asian | 47 | 10.8 (7.3 – 14.3) |
| | Other/Multiracial | 71 | 16.6 (12.5 – 20.8) |
| BMI | Under/Normal (< 25) | 109 | 5.4 (4.3 – 6.6) |
| | Overweight (25–29.9) | 250 | 10.3 (8.5 – 12.0) |
| | Obese (≥ 30) | 589 | 22.0 (19.8 – 24.2) |

Cases are unweighted counts; prevalence estimates are survey-weighted.

### Table 2. Adjusted odds ratios for diabetes

| Comparison | Adjusted OR (95% CI) |
|---|---|
| Age 40–59 vs 20–39 | 4.77 (3.51 – 6.48) |
| Age 60+ vs 20–39 | 10.62 (7.89 – 14.29) |
| Male vs Female | 1.32 (1.04 – 1.68) |
| Mexican American vs Non-Hispanic White | 2.04 (1.37 – 3.02) |
| Non-Hispanic Asian vs Non-Hispanic White | 1.97 (1.21 – 3.21) |
| Non-Hispanic Black vs Non-Hispanic White | 2.31 (1.69 – 3.15) |
| Other Hispanic vs Non-Hispanic White | 1.38 (0.88 – 2.15) |
| Other/Multiracial vs Non-Hispanic White | 1.74 (1.27 – 2.38) |
| Obese vs Under/Normal BMI | 4.85 (3.62 – 6.49) |
| Overweight vs Under/Normal BMI | 1.79 (1.53 – 2.11) |

All variables are entered together, so each odds ratio is adjusted for the others.

![Forest plot of adjusted odds ratios](output/odds_ratio_forest.png)

## Limitations

- **Cross-sectional data.** The results show associations, not causes.
- **Single HbA1c measurement.** Clinical diagnosis usually needs a repeat test, and fasting glucose was not used, so some participants may be misclassified.
- **Lab instrument change.** The HbA1c instrument changed during the 2021–2023 cycle (Tosoh G8 to Bio-Rad D-100).
- **Lower response rates.** Response rates in this cycle were lower than in earlier cycles, which NCHS addressed in the survey weights.
- **Diabetes type not distinguished.** Type 1 and type 2 diabetes are combined.
- **BMI categories.** Standard WHO cut-offs were used for all groups, although lower cut-offs are often recommended for Asian populations.
- **Small subgroups.** Some groups have few cases (for example, 47 Non-Hispanic Asian adults with diabetes), so their confidence intervals are wide.

## How to run

1. Open SAS Studio (SAS OnDemand for Academics or SAS Viya).
2. Upload `programs/nhanes_diabetes.sas` and run it.
3. The program creates a project folder in your home directory, downloads the four XPT files from the CDC website, and writes the outputs to `NHANES_Diabetes/output`.

If your SAS environment cannot reach the internet, download the four files manually (links in [`data/README.md`](data/README.md)), upload them to `NHANES_Diabetes/data_raw`, and skip Step 1 of the program.

## Repository structure

```
nhanes-diabetes-sas/
├── README.md
├── programs/
│   └── nhanes_diabetes.sas      # full analysis, Steps 0–11
├── output/
│   ├── diabetes_by_age.png
│   ├── odds_ratio_forest.png
│   └── nhanes_diabetes_report.pdf
└── data/
    └── README.md                # data sources and download links
```

## SAS skills demonstrated

- Downloading data with `PROC HTTP` and reading SAS transport files with the `XPORT` engine
- Macros to repeat download and import steps
- Merging tables with `PROC SQL` left joins
- Data preparation in the DATA step: conditional logic, `PROC FORMAT`, labels
- Survey-weighted analysis with `PROC SURVEYFREQ` and `PROC SURVEYLOGISTIC`, including domain analysis
- Capturing results with `ODS OUTPUT` and building publication-style tables
- Graphics with `PROC SGPLOT` (bar chart with confidence intervals, forest plot)
- Reports with `ODS PDF`

## Author

**Che-An (Andy) Chou**
chouchean813@gmail.com

---

*This project uses publicly available, de-identified data. It is a portfolio project and is not intended as clinical guidance.*
