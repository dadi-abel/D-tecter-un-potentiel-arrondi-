/* Adapted from AB15003_Check_Rounded_Potential.sas (dadi-abel/D-tecter-un-potentiel-arrondi-)
 * Block: "CHECK ROUNDED POTENTIAL FOR Systolic Blood Pressure (mmHg)"
 *
 * Original reads SET AB15003.REP_VS from an external LIBNAME pointed at a
 * Windows network share (H:\AB15003\01_Data Bases\01_LS_Prod, readonly) and
 * exports the result via ODS tagsets.excelxp to a hardcoded H:\ path. Both
 * are replaced here: REP_VS is a small inline mock of vital-signs records
 * (COUNTRYID SITEID SBP), and the ODS Excel export is swapped for a
 * PROC PRINT of the classification so the result shows up in the listing.
 * Everything between those two edits — the last-digit extraction via
 * PUT/SUBSTR, the PROC SQL two-stage GROUP BY tally, and the >50% rounding
 * classification — is the study author's own logic, unmodified.
 */

data REP_VS;
  length COUNTRYID $2 SITEID $4;
  input COUNTRYID $ SITEID $ SBP;
  datalines;
FR S001 120
FR S001 130
FR S001 140
FR S001 150
FR S001 125
FR S001 118
FR S001 100
FR S001 145
FR S001 132
FR S001 128
US S002 121
US S002 133
US S002 147
US S002 119
US S002 126
US S002 138
US S002 142
US S002 129
US S002 117
US S002 124
;
run;

DATA REP_VS (KEEP = COUNTRYID SITEID SBP LASTDIGIT);
RETAIN COUNTRYID SITEID SBP LASTDIGIT;
SET REP_VS;
SBP1 = PUT(SBP,3.);
IF LENGTH(SBP1) = 3
THEN LASTDIGIT = SUBSTR(SBP1,3,1);
IF LENGTH(SBP1) = 2
THEN LASTDIGIT = SUBSTR(SBP1,2,1);
RUN;

PROC SORT DATA = REP_VS; BY SITEID; RUN;

proc sql ;
	create table REP_VS1 as
	select distinct SITEID,LASTDIGIT,count(LASTDIGIT) as OCCURENCE
	from REP_VS
	group by SITEID,LASTDIGIT;
run;

proc sql ;
	create table REP_VS2 as
	select distinct SITEID,LASTDIGIT, OCCURENCE, sum(OCCURENCE) as TOTAL_OCC
	from REP_VS1
	group by SITEID;
run;

DATA RESULT;
SET REP_VS2;
LENGTH RESULT $25.;
IF LASTDIGIT IN ("0", "5")
AND (OCCURENCE/TOTAL_OCC)*100 > 50
THEN RESULT = "POTENTIAL ROUNDING";
ELSE IF LASTDIGIT IN ("0", "5")
AND (OCCURENCE/TOTAL_OCC)*100 <= 50
THEN RESULT = "NO POTENTIAL ROUNDING";
DROP TOTAL_OCC;
RUN;

PROC PRINT DATA = RESULT NOOBS;
  TITLE "Systolic Blood Pressure (mmHg) — rounding check by site";
RUN;
