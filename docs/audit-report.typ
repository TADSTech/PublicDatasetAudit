#set page(
  paper: "a4", 
  margin: (
    top: 1in, 
    bottom: 1.15in, 
    left: 1in, 
    right: 1in
  )
)

#set text(font: "Caladea", size: 12pt)
#set heading(numbering: "1.")

#set document(
  title: "Public Dataset Audit Report",
  author: "Data Auditor",
  date: auto,
)

#set page(numbering: "1", number-align: center)

#let title_page = [
  #align(center)[
    #text(size: 28pt, weight: "bold")[Public Dataset Audit Report]
    
    #v(5em)
    
    #text(size: 24pt)[Comprehensive analysis of dataset quality, issues, and recommendations]
    
    

    #align(bottom)[
        #text(size: 14pt, )[
        Author: Michael Tunwashe (TADS) \
        Last Updated: #datetime.today().display("[month repr:long] [day], [year]") \
      ]
    ]


  ]
]



#title_page

#pagebreak()

#outline()

#pagebreak()

#heading(numbering: none)[Executive Summary & Dataset Overview]

This report documents the comprehensive audit of a public dataset used for classifying fraudulent firms based on audit risk indicators. The audit identifies data quality issues, provides statistical summaries, and offers recommendations for data improvement.

#v(1em)

#table(
  columns: (1fr, 1fr),
  stroke: 0.5pt,
  inset: 8pt,
  [*Dataset Information*], [*Quality Metrics*],
  [
    - *Source*: Kaggle Audit Data
    - *Description*: Audit Risk Dataset
    - *Total Records*: 776 rows
    - *Total Columns*: 27 columns
    - *File Size*: 79.29 KB
    - *Audit Date*: February 1, 2026
  ],
  [
    - *Completeness Score*: 100.00%
    - *Uniqueness Score*: 98.32%
    - *Type Consistency*: 100.00%
    - *Value Range Score*: 90.41%
    - *Overall Quality Score*: 98.12%
  ]
)

#v(1em)

=== Key Findings

#table(
  columns: (auto, auto, auto),
  stroke: 0.5pt,
  inset: 6pt,
  [*Metric*], [*Count*], [*Percentage*],
  [Missing Values], [1], [0.00%],
  [Duplicate Rows], [13], [1.68%],
  [Total Outliers], [1,935], [9.59%],
  [Unique Locations], [45], [N/A],
  [High Risk Records], [305], [39.30%],
  [Low Risk Records], [471], [60.70%],
)

#v(1em)

=== Critical Issues

+ *Duplicate Column Names*: The column "Score_B" appears twice in the dataset, causing data loss during import
+ *Significant Outliers*: Multiple columns contain extreme values requiring review
+ *Duplicate Records*: 13 duplicate rows identified and removed during cleaning

#pagebreak()

= Data Quality Assessment

== Missing Values Analysis

The dataset demonstrates excellent completeness with only 1 missing value detected across all 20,952 data elements.

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt,
  inset: 6pt,
  [*Metric*], [*Value*], [*Assessment*],
  [Total Elements], [20,952], [776 rows × 27 cols],
  [Missing Count], [1], [Excellent],
  [Missing Percentage], [0.00%], [✓ Passed],
)

#v(0.5em)
*Finding*: The dataset is highly complete. The single missing value represents a negligible data quality concern.

== Duplicate Records Analysis

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt,
  inset: 6pt,
  [*Metric*], [*Value*], [*Assessment*],
  [Total Rows], [776], [Original count],
  [Duplicate Rows], [13], [1.68%],
  [Unique Rows], [763], [After cleaning],
)

#v(0.5em)
*Finding*: 13 duplicate records were identified (1.68% of total). These have been removed in the cleaned dataset.

*Recommendation*: Implement unique constraints on data ingestion to prevent future duplicates.

== Data Type Consistency

The dataset columns use consistent data types, with 26 numeric columns and 1 identifier column (LOCATION_ID).

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt,
  inset: 6pt,
  [*Data Type*], [*Column Count*], [*Examples*],
  [float64], [24], [Sector_score, Risk_A, Audit_Risk],
  [int64], [2], [LOCATION_ID, Risk],
  [object], [1], [LOCATION_ID (mixed)],
)

#v(0.5em)
*Critical Issue*: The column "Score_B" appears *twice* in the original CSV file. When loaded into pandas, the second instance overwrites the first, causing data loss. This is a significant schema issue.

*Recommendation*: Review the original data source and rename duplicate columns to Score_B1 and Score_B2 or similar unique identifiers.

== Outliers and Anomalies

Significant outliers were detected in multiple columns using the IQR (Interquartile Range) method:

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt,
  inset: 6pt,
  [*Column*], [*Outlier Count*], [*Percentage*],
  [Money_Value], [118], [15.21%],
  [TOTAL], [130], [16.75%],
  [Inherent_Risk], [137], [17.65%],
  [Audit_Risk], [133], [17.14%],
  [PARA_B], [138], [17.78%],
  [Score], [4], [0.52%],
)

#v(0.5em)
*Total Outliers*: 1,935 across all numeric columns (9.59% of numeric data)

*Finding*: The high proportion of outliers in risk-related columns may be expected behavior for audit data, where extreme values often indicate high-risk entities. However, these should be reviewed by domain experts.

#pagebreak()

= Issues Identified

== High Priority

+ *Duplicate Column Name (Score_B)*: The CSV file contains two columns with the same name "Score_B". This causes data loss when imported, as pandas overwrites the first column with the second. *Impact*: Loss of an entire column of data. *Action Required*: Modify source data to use unique column names.

+ *Duplicate Records*: 13 rows (1.68%) are exact duplicates. *Impact*: Inflated statistics and potential model bias. *Action Required*: Implement deduplication in data pipeline.

== Medium Priority

+ *High Outlier Percentage*: Several columns have 15-18% outliers (Money_Value, TOTAL, Inherent_Risk, Audit_Risk, PARA_B). *Impact*: May affect statistical analyses and model training. *Action Required*: Review with domain experts to determine if these are valid extreme values or data errors.

+ *Inconsistent Risk Naming Conventions*: Column names use mixed casing patterns (Risk_A, RiSk_E, CONTROL_RISK). *Impact*: Code maintenance challenges. *Action Required*: Standardize column naming convention.

== Low Priority

+ *LOCATION_ID Mixed Types*: LOCATION_ID contains both numeric IDs and text location names (e.g., "LOHARU"). *Impact*: Minor - requires string handling. *Action Required*: Document the expected format.

#pagebreak()

= Recommendations

== Data Cleaning
1. Remove the 13 identified duplicate rows (completed in cleaned dataset)
2. Rename duplicate "Score_B" columns in source data to unique identifiers
3. Standardize column naming convention to snake_case (e.g., `risk_a`, `control_risk`)
4. Review and validate outliers with domain experts before removing

== Validation Rules
1. Implement unique row constraints to prevent duplicate entries
2. Add range validation for risk scores (ensure 0-1 probability bounds where applicable)
3. Validate LOCATION_ID against an approved list of location identifiers
4. Add schema validation to ensure column uniqueness

== Documentation
1. Create a data dictionary documenting each column's purpose, expected range, and data type
2. Document the calculation methodology for derived risk scores
3. Maintain version control for data schema changes

== Monitoring
1. Implement automated data quality checks in the ingestion pipeline
2. Set up alerts for duplicate detection exceeding 1% threshold
3. Monitor outlier percentages over time to detect data drift
4. Schedule periodic audits (quarterly recommended)

#pagebreak()

= Appendix

== Column Descriptions

#table(
  columns: (auto, auto, 1fr),
  stroke: 0.5pt,
  inset: 5pt,
  [*Column*], [*Type*], [*Description*],
  [Sector_score], [float64], [Risk score by business sector],
  [LOCATION_ID], [object], [Unique identifier for audit location],
  [PARA_A], [float64], [Parameter A value for risk calculation],
  [Score_A], [float64], [Score derived from Parameter A],
  [Risk_A], [float64], [Risk component from Parameter A],
  [PARA_B], [float64], [Parameter B value for risk calculation],
  [Score_B], [float64], [Score derived from Parameter B (DUPLICATE)],
  [Risk_B], [float64], [Risk component from Parameter B],
  [TOTAL], [float64], [Total sum of parameters],
  [numbers], [float64], [Numeric indicator],
  [Risk_C], [float64], [Risk component C],
  [Money_Value], [float64], [Monetary value associated with record],
  [Score_MV], [float64], [Score based on monetary value],
  [Risk_D], [float64], [Risk component D],
  [District_Loss], [float64], [Loss value by district],
  [PROB], [float64], [Probability score],
  [RiSk_E], [float64], [Risk component E],
  [History], [float64], [Historical risk indicator],
  [Prob], [float64], [Secondary probability measure],
  [Risk_F], [float64], [Risk component F],
  [Score], [float64], [Composite score],
  [Inherent_Risk], [float64], [Calculated inherent risk],
  [CONTROL_RISK], [float64], [Control risk assessment],
  [Detection_Risk], [float64], [Detection risk level],
  [Audit_Risk], [float64], [Overall audit risk score],
  [Risk], [int64], [Binary classification (0=Low, 1=High)],
)

== Risk Distribution Summary

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt,
  inset: 6pt,
  [*Risk Class*], [*Count*], [*Percentage*],
  [Low Risk (0)], [471], [60.70%],
  [High Risk (1)], [305], [39.30%],
  [*Total*], [*776*], [*100%*],
)

== Statistical Summary (Selected Columns)

#table(
  columns: (auto, auto, auto, auto, auto),
  stroke: 0.5pt,
  inset: 4pt,
  [*Column*], [*Mean*], [*Std Dev*], [*Min*], [*Max*],
  [Audit_Risk], [8.45], [19.82], [0.28], [577.51],
  [Inherent_Risk], [23.67], [56.10], [1.40], [817.07],
  [Money_Value], [21.71], [76.16], [0.00], [935.03],
  [TOTAL], [19.23], [51.12], [0.00], [1,250.83],
)

== References

- *Dataset Source*: Kaggle - Audit Data
- *Original Dataset*: UCI Machine Learning Repository (Audit Risk)
- *Audit Methodology*: Based on IQR outlier detection and data profiling techniques
- *Tools Used*: Python (pandas, numpy, matplotlib, plotly), Typst
