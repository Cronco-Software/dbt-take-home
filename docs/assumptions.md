# Assumptions and decisions

This is written by humans, for humans.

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
This manifests as care episode events associated with entities clearly named with TEST and do not follow the standard convention for entity IDs.  These observations are to be ignored by analytics systems.

## Expect data entry errors in Salesforce account names
The 'alder ridge logistics' child account of 'Alder Ridge Logistics' is a data entry error on the name only, and the child account was created for a valid business purpose.

## The apparent scale discrepancy in fee schedules is a data formatting issue and not a data entry issue
The "is it 12% or 1,200% ?" question that arises when looking at fee schedule discounts is an expected difference in data formatting and we should be normalizing those values.  In reality, this could be any number of problems that would need the input of SMEs to figure out how to handle.

## The parent-chid relationship between accounts is only 1 layer deep
We could potentially have infinitely-deep layers of the parent/child account hierarchy, but for the purposes of this demo a child account can only be associated with a top-level account that is it's own parent.  If we did need to support n-layer hierarchies, the int_account_hierarchy model would project current level data, depth, immediate parent data, and top level parent data.

## Program terms and fee schedules start of the first of a month and run through the end of a month
All observed data behaves this way, so it is a safe assumption for the demo.  If this isn't the case in production, we would likely need to think about prorating platform fees and other such edge cases.

## "Current status" and the purpose of the "as-of" date
Also, we are living in a magical wonderland where timezones do not exist, leap year is abolished, and the entire world has agreed to use UTC for all things date and time related.  The as-of date represents the state of the universe as expressed in this demo.  i.e. events that occur after the as-of dat are ignored, as well as any dimensions that are not "effective" by the as-of date.  In reality, I would expect to use a data vault, dbt snapshot, or other representation of slowly-moving dimensions and support resolving as-of at query time for an arbitrary as-of date.

## Episode event records with the same episode and timestamp are duplicates
In production we may need to get more sophisticated with how we determine what the true "current" status of an episode is.  In this demo, we are selecting the event with the most recent timestamp within an episode id.

## Completed episodes with no surgery date are excluded
We are treating those documents as defective and excluding them from calculations/analysis.  In the real world, we would need to identity defective facts, work with relevant SMEs to cure them, and have a standard method for representing those facts in the interim between the problem being identified and being fixed.

## The financial calendar neatly lines up with the yearly calendar
e.g. Q2 is start of month in April and runs up to the end of month in June.  My real-world experience dealing with financial calendars would argue against this approach . . . but this is what we are doing for the demo.

## Revenue at risk is defined as projected shortfall at current pacing for the fee schedule term
Without any other guidance in the instructions, this seems the most relevant and the calculation is readable.  This does however mean that early-term projections are going to be noisy and unreliable, so that should be taken into consideration when using this value for decision making.  It also assumes a uniform distribution of when in the term we would expect episodes to be completed, which might not match up with reality.

## The utilization risk score definition
This is in reference to the "2b. Utilization risk" report.  The risk score chosen gets the scale from the total revenue at risk and is normalized by the remaining term length.  In effect, it is a measure of dollar value at risk compared to how much time we have to do something so it contains elements of both impact and urgency.  It's reported at the log scale mostly to get it down to a single-digit value that will look good on a dashboard.  The notification cutoff was set at 3 somewhat arbitrarily, and that number would certainly take the input of the client success folks to help understand what their capacity looks like and if/how then want to intervene.

