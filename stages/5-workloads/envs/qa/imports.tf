# One-off import (2026-12-01): the apply created the Cloud SQL instance bnt-qa-app-pg, but Terraform lost the
# answer while waiting for the operation ("Error waiting for Create Instance:" with no detail), so the instance
# exists in GCP and is missing from the state. This block adopts it on the next apply instead of trying to
# create it again (which would fail with "already exists").
#
# Remove this file after that apply: an import block for an instance that does not exist fails the plan, so
# leaving it would break the next apply after destroy.yml.
import {
  to = module.app["app"].google_sql_database_instance.pg[0]
  id = "projects/bnt-qa-app-5472/instances/bnt-qa-app-pg"
}
