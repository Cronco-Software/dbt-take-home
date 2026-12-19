# Assumptions and decisions

Cases the business rules don't cover, and the decision made for each. Referenced from the README and models.

## There is a meaningful distinction between data pipeline issues and source data integrity issues
Data platform issues are curable by the data team.  These include, but are not limited to:
- Schema drift in feeds from source systems
- Data formatting differences between systems
- "Gremlins" e.g. true duplicate records, rare events causing dirty reads or partial snapshots, platform issues causing missed or incomplete pipeline runs, ect.

The data team is responsible for fixing these issues and has full agency to do so.  As the universe generates new and exiting ways for data pipelines to break, the resolution should include the observability to detect that same class of error and the agent skills or playbooks to triage it faster next time. 

Examples of source data integrity would be:
- Internally-inconsistent event data e.g. dates that should be within weeks of each other are years apart
- Novel constant or enum values e.g. an `episode_event` observation with `episode_status` of "RESCHEDULED"
- Anomalous numeric values.  i.e is that billing adjustment of -42500.00 legit? It is an order of magnitude increase from the next highest.

The data team is responsible for identifying these issues. A materially-incorrect value in source data that goes unnoticed and is used to make business decisions should be considered a failure state in the analytics ecosystem.  However, we will need to partner with subject matter experts to cure the underlying issue.  It is in our best interest to make that process as frictionless as possible. Careful consideration should be put into how to handle facts and events while the issue is being addressed by the SME, e.g. should we estimate a material value and include that estimate in top-level reporting, use the value as is, or exclude the observation?

## There is a valid business reason to process test transactions in the production system
This manifests as care episode events associated with entities clearly named with `TEST` and do not follow the standard convention for entity IDs.  These observations are to be ignored by analytics systems.

## Expect data entry errors in Salesforce account names
The 'alder ridge logistics' child account of 'Alder Ridge Logistics' is a data entry error on the name only, and the child account was created for a valid business purpose.

## The apparent scale discrepancy in fee schedules is a data formatting issue and not a data entry issue
The "is it 12% or 1,200% ?" question that arises when looking at fee schedule discounts is an expected difference in data formatting and we should be normalizing those values.

## The parent-chid relationship between accounts is only 1 layer deep
We could potentially have infinitely-deep layers of the parent/child account hierarchy, but for the purposes of this demo a child account can only be associated with a top-level account that is it's own parent.  If we did need to support n-layer hierarchies, the int_account_hierarchy model would project current level data, depth, immediate parent data, and top level parent data.

## Program terms and fee schedules start of the first of a month and run through the end of a month
All observed data behaves this way, so it is a safe assumption for the demo.  If this isn't the case in production, we would likely need to think about prorating platform fees and other such edge cases.

