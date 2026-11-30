package main

import rego.v1

# Run with: conftest verify --policy policies

full_labels := {"env": "qa", "app": "app", "owner": "devops", "cost_center": "cc", "managed_by": "terraform"}

sql(user_labels) := {"resource_changes": [{
	"address": "a",
	"type": "google_sql_database_instance",
	"change": {"after": {"settings": [{"user_labels": user_labels}]}},
}]}

test_sql_labels_in_settings_pass if {
	count(deny) == 0 with input as sql(full_labels)
}

test_sql_without_labels_is_denied if {
	count(deny) == 1 with input as sql({})
}

test_bucket_labels_still_read_from_labels if {
	count(deny) == 0 with input as {"resource_changes": [{
		"address": "b",
		"type": "google_storage_bucket",
		"change": {"after": {"labels": full_labels}},
	}]}
}
