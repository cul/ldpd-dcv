# Fixture Solr documents

`bundle exec rails dlc:index:fixtures` indexes every `*.json` file in this directory into the Solr core
configured in `config/solr.yml`. Add `clear=true` to delete everything in the core first.

## Format

Each file is named after an object's PID, with every non-alphanumeric character replaced by an
underscore (so `cul:abc123` is in `cul_abc123.json`). It holds a JSON array: the object's Solr document,
followed by any "proxy" documents built from the object's structMetadata. A file holding a single JSON
object (one document) is also accepted.

## Where they come from

They are exported from production by the old DLC app's `dcv:index:export` rake task, which writes each
PID's documents without indexing them, and by default also exports each PID's public child assets and
the sites it is published to. For example, on the old app's branch:

    bundle exec rake dcv:index:export list=tmp/fixture_pids.txt output_dir=tmp/fixtures

## Before committing files here

These files are public once they are committed. Only public records belong here.

- Check for staff names and email addresses.
- Replace the real S3 bucket names in `object_profile_ssm` (each datastream's `dsLocation`) with
  placeholders, keeping the rest of each location:
  - the access bucket → `s3://PLACEHOLDER_ACCESS_BUCKET_NAME`
  - the preservation bucket → `s3://PLACEHOLDER_PRESERVATION_BUCKET_NAME`
  - the working bucket → `s3://PLACEHOLDER_WORKING_BUCKET_NAME`

  A new export writes the real names again, so do this after every export.
