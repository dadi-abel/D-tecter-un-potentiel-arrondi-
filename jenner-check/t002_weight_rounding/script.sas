/* Adapted from AB15003_Check_Rounded_Potential.sas (dadi-abel/D-tecter-un-potentiel-arrondi-)
 * Block: "CHECK ROUNDED POTENTIAL FOR THE WEIGHT"
 *
 * Original reads SET AB15003.REP_VS from an external LIBNAME pointed at a
 * Windows network share (H:\AB15003\01_Data Bases\01_LS_Prod, readonly) and
 * exports the result via ODS tagsets.excelxp to a hardcoded H:\ path. Both
 * are replaced here: REP_VS is a small inline mock of vital-signs records
 * (COUNTRYID SITEID WEIGHT), and the ODS Excel export is swapped for a
 * PROC PRINT of the classification so the result shows up in the listing.
 * The WEIGHT block differs from the SBP/DBP blocks in the same study script:
 * it first uses SCAN(WEIGHT, 2, '.') to detect whether a reading carries a
 * decimal component, and only computes a last-digit for whole-number
 * readings — that decimal guard, the PUT/SUBSTR extraction, the PROC SQL
 * two-stage GROUP BY tally, and the >50% rounding classification are the
 * study author's own logic, unmodified.
 */

data REP_VS;
  length COUNTRYID $2 SITEID $4;
  input COUNTRYID $ SITEID $ WEIGHT;
  datalines;
FR S001 70
FR S001 80
FR S001 65.5
FR S001 90
FR S001 75
FR S001 60
FR S001 85.2
FR S001 95
FR S001 70
FR S001 100
US S002 72.3
US S002 68
US S002 78
US S002 88
US S002 92
US S002 82
US S002 66
US S002 74.8
US S002 84
US S002 96
;
run;

DATA REP_VS_WEIGHT (KEEP = COUNTRYID SITEID WEIGHT LASTDIGIT);
RETAIN COUNTRYID SITEID WEIGHT LASTDIGIT ;
SET REP_VS;
DEC = SCAN(WEIGHT,2 , '.');
WEIGHT1 = PUT(WEIGHT,3.);

IF DEC EQ "" AND LENGTH(WEIGHT1) = 3
THEN LASTDIGIT = SUBSTR(WEIGHT1,3,1);

ELSE IF DEC EQ "" AND LENGTH(WEIGHT1) = 2
THEN LASTDIGIT = SUBSTR(WEIGHT1,2,1);

ELSE LASTDIGIT = "";

RUN;

DATA REP_VS_WEIGHT; SET REP_VS_WEIGHT; WHERE LASTDIGIT NE "" ; RUN;

PROC SORT DATA = REP_VS_WEIGHT; BY SITEID; RUN;

proc sql ;
	create table REP_VS_WEIGHT1 as
	select distinct SITEID,LASTDIGIT,count(LASTDIGIT) as OCCURENCE
	from REP_VS_WEIGHT
	group by SITEID,LASTDIGIT;
run;

proc sql ;
	create table REP_VS_WEIGHT2 as
	select distinct SITEID,LASTDIGIT, OCCURENCE, sum(OCCURENCE) as TOTAL_OCC
	from REP_VS_WEIGHT1
	group by SITEID;
run;

DATA RESULT_WEIGHT;
SET REP_VS_WEIGHT2;
LENGTH RESULT $25.;
IF LASTDIGIT IN ("0", "5")
AND (OCCURENCE/TOTAL_OCC)*100 > 50
THEN RESULT = "POTENTIAL ROUNDING";
ELSE IF LASTDIGIT IN ("0", "5")
AND (OCCURENCE/TOTAL_OCC)*100 <= 50
THEN RESULT = "NO POTENTIAL ROUNDING";
DROP TOTAL_OCC;
RUN;

PROC PRINT DATA = RESULT_WEIGHT NOOBS;
  TITLE "Weight — rounding check by site";
RUN;
