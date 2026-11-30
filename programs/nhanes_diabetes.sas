/**********************************************************************
 Project : Diabetes Prevalence and Risk Factors in US Adults
           NHANES August 2021 - August 2023
 Author  : Che-An Chou
 Tools   : SAS Studio (SAS Viya)

 Research question:
   What is the prevalence of diabetes among US adults, and how is it
   associated with age, sex, race/ethnicity and BMI?

 Data (public, CDC/NCHS):
   DEMO_L  - Demographics, survey design variables and weights
   DIQ_L   - Diabetes questionnaire
   GHB_L   - Glycohemoglobin (HbA1c) lab result
   BMX_L   - Body measures (BMI)
   https://wwwn.cdc.gov/nchs/nhanes/continuousnhanes/default.aspx?Cycle=2021-2023

 Version history:
   v1  First full analysis
   v2  Diabetes defined only within the analysis population;
       clean results tables and a forest plot; shorter PDF report
   v3  Fixed C statistic, CI formatting, chart labels and axis ticks
   v4  Borderline (DIQ010=3) classified as no diabetes; adults with
       refused/don't know/missing DIQ010 and HbA1c < 6.5% excluded
**********************************************************************/

/* Show procedure output in English (remove this line if your
   environment does not allow the LOCALE option to be changed) */
options locale=en_US;


/*====================================================================
  STEP 0. Set up folders and libraries
====================================================================*/
%let proj    = %sysget(HOME)/NHANES_Diabetes;
%let rawpath = &proj/data_raw;
%let outpath = &proj/output;

options dlcreatedir;
libname proj "&proj";
libname rawdir "&rawpath";
libname outdir "&outpath";
libname proj clear;
libname rawdir clear;
libname outdir clear;

libname nh "&proj";      /* permanent library for the analysis tables */


/*====================================================================
  STEP 1. Download the four XPT files from the CDC website
  If your SAS environment cannot reach the internet, download the
  files in your browser, upload them to the data_raw folder, and
  skip this step.
====================================================================*/
%macro getxpt(file);
    filename dl "&rawpath/&file..xpt";
    proc http
        url="https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/&file..xpt"
        out=dl
        method="get";
    run;
    filename dl clear;
%mend getxpt;

%getxpt(DEMO_L)
%getxpt(DIQ_L)
%getxpt(GHB_L)
%getxpt(BMX_L)


/*====================================================================
  STEP 2. Read the XPT files into SAS tables (XPORT engine)
====================================================================*/
%macro readxpt(file);
    libname x xport "&rawpath/&file..xpt";
    data work.&file;
        set x.&file;
    run;
    libname x clear;
%mend readxpt;

%readxpt(DEMO_L)
%readxpt(DIQ_L)
%readxpt(GHB_L)
%readxpt(BMX_L)

/* SHORT lists variable names only. Some DEMO_L labels contain
   characters that cannot be displayed in a UTF-8 session. */
proc contents data=work.demo_l varnum short; run;
proc contents data=work.diq_l  varnum short; run;
proc contents data=work.ghb_l  varnum short; run;
proc contents data=work.bmx_l  varnum short; run;


/*====================================================================
  STEP 3. Merge the files by participant ID (SEQN)
  DEMO_L is the base table so every participant stays in the data.
  Keeping all rows is required for correct survey variance estimation.
====================================================================*/
proc sql;
    create table work.merged as
        select d.SEQN,
               d.RIDAGEYR,          /* age in years                  */
               d.RIAGENDR,          /* sex                           */
               d.RIDRETH3,          /* race/ethnicity                */
               d.WTMEC2YR,          /* MEC exam weight               */
               d.SDMVSTRA,          /* masked variance stratum       */
               d.SDMVPSU,           /* masked variance PSU           */
               q.DIQ010,            /* doctor told you have diabetes */
               g.LBXGH,             /* HbA1c (%)                     */
               b.BMXBMI             /* BMI (kg/m2)                   */
            from work.demo_l as d
                 left join work.diq_l as q on d.SEQN = q.SEQN
                 left join work.ghb_l as g on d.SEQN = g.SEQN
                 left join work.bmx_l as b on d.SEQN = b.SEQN;
quit;


/*====================================================================
  STEP 4. Create analysis variables
====================================================================*/
proc format;
    value sexf    1 = "Male"
                  2 = "Female";
    value racef   1 = "Mexican American"
                  2 = "Other Hispanic"
                  3 = "Non-Hispanic White"
                  4 = "Non-Hispanic Black"
                  6 = "Non-Hispanic Asian"
                  7 = "Other/Multiracial";
    value diabf   0 = "No diabetes"
                  1 = "Diabetes";
run;

data nh.analysis;
    set work.merged;

    length AgeGroup $ 5 BMIGroup $ 15;

    /* Diabetes status (requires an HbA1c result)
       Diabetes    = self-reported diagnosis OR HbA1c >= 6.5%
       No diabetes = reported "no" or "borderline" AND HbA1c < 6.5%
       Unknown     = refused / don't know / missing AND HbA1c < 6.5%
       DIQ010: 1 = yes, 2 = no, 3 = borderline, 7 = refused, 9 = don't know */
    if not missing(LBXGH) then do;
        if DIQ010 = 1 or LBXGH >= 6.5 then Diabetes = 1;
        else if DIQ010 in (2, 3) then Diabetes = 0;
        else Diabetes = .;
    end;

    /* Analysis population: adults aged 20+ who were examined and have
       a known diabetes status and a BMI measurement */
    InAnalysis = (RIDAGEYR >= 20 and WTMEC2YR > 0
                  and not missing(Diabetes) and not missing(BMXBMI));

    /* Flag adults excluded only because diabetes status is unknown */
    ExclUnknownDM = (RIDAGEYR >= 20 and WTMEC2YR > 0
                     and not missing(LBXGH) and not missing(BMXBMI)
                     and missing(Diabetes));

    /* Age groups */
    if 20 <= RIDAGEYR < 40 then AgeGroup = "20-39";
    else if 40 <= RIDAGEYR < 60 then AgeGroup = "40-59";
    else if RIDAGEYR >= 60 then AgeGroup = "60+";

    /* BMI categories */
    if missing(BMXBMI) then BMIGroup = " ";
    else if BMXBMI < 25 then BMIGroup = "Under/Normal";
    else if BMXBMI < 30 then BMIGroup = "Overweight";
    else BMIGroup = "Obese";

    format RIAGENDR sexf. RIDRETH3 racef. Diabetes diabf.;
    label RIDAGEYR = "Age (years)"
          RIAGENDR = "Sex"
          RIDRETH3 = "Race/Ethnicity"
          LBXGH    = "HbA1c (%)"
          BMXBMI   = "BMI (kg/m2)"
          Diabetes = "Diabetes status";
run;


/*====================================================================
  STEP 5. Data quality checks (unweighted)
====================================================================*/
/* Answers to DIQ010 among adults 20+ with an HbA1c result */
title "DIQ010 (Doctor Told You Have Diabetes) - Adults 20+ with HbA1c";
proc freq data=nh.analysis;
    where RIDAGEYR >= 20 and WTMEC2YR > 0
          and not missing(LBXGH) and not missing(BMXBMI);
    tables DIQ010 / missing;
run;

/* Number excluded because diabetes status is unknown */
title "Adults Excluded Because Diabetes Status Is Unknown";
proc freq data=nh.analysis;
    tables ExclUnknownDM / nocum;
run;

title "Data Quality Checks - Analysis Population (Unweighted)";
proc means data=nh.analysis n nmiss mean min max maxdec=1;
    where InAnalysis = 1;
    var RIDAGEYR LBXGH BMXBMI;
run;

proc freq data=nh.analysis;
    where InAnalysis = 1;
    tables RIAGENDR RIDRETH3 AgeGroup BMIGroup Diabetes / missing;
run;
title;


/*====================================================================
  STEP 6. Weighted prevalence of diabetes
  NHANES uses a complex sample design, so the SURVEY procedures are
  used with STRATA, CLUSTER and WEIGHT. Crossing every table with
  InAnalysis gives estimates for the analysis population without
  deleting rows (domain analysis). Results are saved to a table and
  printed in a clean format in STEP 8.
====================================================================*/
ods select none;
proc surveyfreq data=nh.analysis;
    strata  SDMVSTRA;
    cluster SDMVPSU;
    weight  WTMEC2YR;
    tables InAnalysis*Diabetes
           InAnalysis*AgeGroup*Diabetes
           InAnalysis*RIAGENDR*Diabetes
           InAnalysis*RIDRETH3*Diabetes
           InAnalysis*BMIGroup*Diabetes / row cl nowt;
    ods output CrossTabs=work.crosstabs;
run;
ods select all;


/*====================================================================
  STEP 7. Weighted logistic regression
  Adjusted odds ratios for diabetes by age, sex, race/ethnicity and
  BMI, estimated within the analysis population (DOMAIN statement).
====================================================================*/
ods select none;
proc surveylogistic data=nh.analysis;
    strata  SDMVSTRA;
    cluster SDMVPSU;
    weight  WTMEC2YR;
    domain  InAnalysis;
    class   AgeGroup (ref="20-39")
            RIAGENDR (ref="Female")
            RIDRETH3 (ref="Non-Hispanic White")
            BMIGroup (ref="Under/Normal") / param=ref;
    model   Diabetes (event="Diabetes") = AgeGroup RIAGENDR RIDRETH3 BMIGroup;
    ods output OddsRatios=work.or_all
               Association=work.assoc_all;
run;
ods select all;


/*====================================================================
  STEP 8. Build clean results tables
====================================================================*/

/* --- Table 1: weighted prevalence --------------------------------*/
data work.prev_table;
    length Characteristic $ 15 Group $ 25 Estimate $ 25;
    set work.crosstabs;

    /* keep the "Diabetes" row of each group within the analysis
       population; total rows have no row percent */
    where InAnalysis = 1 and Diabetes = 1 and not missing(RowPercent);

    if not missing(AgeGroup) then do;
        Characteristic = "Age group";  Group = AgeGroup;  Order = 2;
    end;
    else if not missing(RIAGENDR) then do;
        Characteristic = "Sex";  Group = put(RIAGENDR, sexf.);  Order = 3;
    end;
    else if not missing(RIDRETH3) then do;
        Characteristic = "Race/Ethnicity";  Group = put(RIDRETH3, racef.);  Order = 4;
    end;
    else if not missing(BMIGroup) then do;
        Characteristic = "BMI";  Group = BMIGroup;  Order = 5;
    end;
    else do;
        Characteristic = "Overall";  Group = "All adults 20+";  Order = 1;
    end;

    Estimate = strip(put(RowPercent, 5.1)) || " (" ||
               strip(put(RowLowerCL, 5.1)) || " - " ||
               strip(put(RowUpperCL, 5.1)) || ")";

    keep Order Characteristic Group Frequency RowPercent RowLowerCL RowUpperCL Estimate;
    label Characteristic = "Characteristic"
          Group          = "Group"
          Frequency      = "Cases (n)"
          Estimate       = "Weighted prevalence, % (95% CI)";
run;

proc sort data=work.prev_table;
    by Order;
run;

/* --- Table 2: adjusted odds ratios --------------------------------*/
/* Keep the model for the analysis population only.
   If this step fails, run PROC PRINT on WORK.OR_ALL to check
   how the domain variable is stored. */
data work.or_table;
    length Label $ 60 Estimate $ 25;
    set work.or_all;
    where InAnalysis = 1;
    Seq = _n_;

    Label = compbl(Effect);
    Label = tranwrd(Label, "AgeGroup ", "Age ");
    Label = tranwrd(Label, "RIAGENDR ", "Sex: ");
    Label = tranwrd(Label, "RIDRETH3 ", "");
    Label = tranwrd(Label, "BMIGroup ", "BMI: ");

    Estimate = strip(put(OddsRatioEst, 6.2)) || " (" ||
               strip(put(LowerCL, 6.2)) || " - " ||
               strip(put(UpperCL, 6.2)) || ")";

    keep Seq Label OddsRatioEst LowerCL UpperCL Estimate;
    label Label    = "Comparison"
          Estimate = "Adjusted odds ratio (95% CI)";
run;

/* C statistic of the model for the analysis population.
   The Association table has no domain variable. The domain model is
   written after the overall model, so the last "c" row is used.
   (Diabetes is defined only within the domain, so both models use
   the same observations and give the same C statistic.) */
data _null_;
    set work.assoc_all;
    where Label2 = "c";
    call symputx("cstat", put(nValue2, 5.3));
run;

/* Data for the age bar chart, with a text label above each bar */
data work.age_plot;
    set work.prev_table;
    where Characteristic = "Age group";
    length PctLabel $ 8;
    PctLabel = strip(put(RowPercent, 5.1)) || "%";
    LabelY   = RowUpperCL + 1.5;
run;


/*====================================================================
  STEP 9. Figures (saved as PNG in the output folder)
====================================================================*/
ods listing gpath="&outpath" image_dpi=200;

/* --- Figure 1: prevalence by age group ----------------------------*/
ods graphics / reset imagename="diabetes_by_age" imagefmt=png
               width=6in height=4in;
title "Weighted Diabetes Prevalence by Age Group";
title2 "US adults 20+, NHANES August 2021 - August 2023";
proc sgplot data=work.age_plot noautolegend;
    vbarparm category=Group response=RowPercent /
             limitlower=RowLowerCL limitupper=RowUpperCL
             fillattrs=(color=cx2A6F97);
    text x=Group y=LabelY text=PctLabel / textattrs=(size=10pt weight=bold);
    xaxis label="Age group (years)";
    yaxis label="Prevalence (%)" min=0 offsetmax=0.08;
run;
title;

/* --- Figure 2: forest plot of adjusted odds ratios ----------------*/
ods graphics / reset imagename="odds_ratio_forest" imagefmt=png
               width=7in height=5in;
title "Factors Associated with Diabetes";
title2 "Adjusted odds ratios (95% CI), survey-weighted logistic regression";
proc sgplot data=work.or_table noautolegend;
    scatter y=Label x=OddsRatioEst /
            xerrorlower=LowerCL xerrorupper=UpperCL
            markerattrs=(symbol=squarefilled color=cx2A6F97)
            errorbarattrs=(color=cx2A6F97);
    refline 1 / axis=x lineattrs=(pattern=dash color=gray);
    xaxis type=log logbase=2 logstyle=linear min=0.5 max=16
          values=(0.5 1 2 4 8 16) label="Odds ratio (log scale)";
    yaxis discreteorder=data reverse display=(nolabel);
run;
title;


/*====================================================================
  STEP 10. PDF report with the clean tables and figures
====================================================================*/
footnote1 "Diabetes = self-reported diagnosis or HbA1c >= 6.5%. Borderline counted as no diabetes; unknown status excluded.";
footnote2 "Estimates use MEC exam weights, masked variance strata and PSUs (domain: adults 20+ with HbA1c and BMI).";

ods listing select none;     /* do not write extra PNG files */
ods pdf file="&outpath/nhanes_diabetes_report.pdf" style=journal
        startpage=no nogfootnote;
ods noproctitle;

title "Diabetes Prevalence and Risk Factors in US Adults";
title2 "NHANES August 2021 - August 2023";

proc print data=work.prev_table noobs label;
    var Characteristic Group Frequency Estimate;
    title3 "Table 1. Weighted prevalence of diabetes";
run;

proc print data=work.or_table noobs label;
    var Label Estimate;
    title3 "Table 2. Adjusted odds ratios for diabetes (C statistic = &cstat)";
run;

ods pdf startpage=now;
title3;

ods graphics / reset width=6in height=4in;
proc sgplot data=work.age_plot noautolegend;
    vbarparm category=Group response=RowPercent /
             limitlower=RowLowerCL limitupper=RowUpperCL
             fillattrs=(color=cx2A6F97);
    text x=Group y=LabelY text=PctLabel / textattrs=(size=10pt weight=bold);
    xaxis label="Age group (years)";
    yaxis label="Prevalence (%)" min=0 offsetmax=0.08;
    title3 "Figure 1. Weighted diabetes prevalence by age group";
run;

proc sgplot data=work.or_table noautolegend;
    scatter y=Label x=OddsRatioEst /
            xerrorlower=LowerCL xerrorupper=UpperCL
            markerattrs=(symbol=squarefilled color=cx2A6F97)
            errorbarattrs=(color=cx2A6F97);
    refline 1 / axis=x lineattrs=(pattern=dash color=gray);
    xaxis type=log logbase=2 logstyle=linear min=0.5 max=16
          values=(0.5 1 2 4 8 16) label="Odds ratio (log scale)";
    yaxis discreteorder=data reverse display=(nolabel);
    title3 "Figure 2. Adjusted odds ratios (95% CI)";
run;

ods pdf close;
ods listing select all;
footnote;
ods proctitle;
title;


/*====================================================================
  STEP 11. Show the clean tables in the Results tab
====================================================================*/
title "Table 1. Weighted prevalence of diabetes";
proc print data=work.prev_table noobs label;
    var Characteristic Group Frequency Estimate;
run;

title "Table 2. Adjusted odds ratios for diabetes (C statistic = &cstat)";
proc print data=work.or_table noobs label;
    var Label Estimate;
run;
title;
