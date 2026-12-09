#!/usr/bin/env bash

mkdir -p /srv/gpfdist/team25
cp /srv/gpfdist/taxi_small.csv /srv/gpfdist/team25/taxi_small.csv

psql -h team-05-nn -U team25 -d idp -f 01-load.sql
psql -h team-05-nn -U team25 -d idp -f 02-analytics.sql

rm -f /srv/gpfdist/team25/taxi_small.csv
