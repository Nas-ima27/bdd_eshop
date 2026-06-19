#!/bin/bash

echo "Initialisation SITE1"

sqlplus system/Eshop@XEPDB1 <<EOF
SET SQLBLANKLINES ON
WHENEVER SQLERROR EXIT SQL.SQLCODE
@/scripts/site1/user1.sql
CONNECT site1/site1@XEPDB1
@/scripts/site1/table1.sql
@/scripts/site1/procedure1.sql
@/scripts/site1/data1.sql
@/scripts/site1/indexes1.sql

EXIT;
EOF
