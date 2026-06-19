#!/bin/bash

echo "Initialisation GLOBAL"

sqlplus system/Eshop@XEPDB1 <<EOF
SET SQLBLANKLINES ON
WHENEVER SQLERROR EXIT SQL.SQLCODE
@/scripts/global/userG.sql
CONNECT globaldb/globaldb@XEPDB1
@/scripts/global/links.sql
@/scripts/global/views.sql
@/scripts/global/triggers.sql
@/scripts/global/indexes.sql
EXIT;
EOF
