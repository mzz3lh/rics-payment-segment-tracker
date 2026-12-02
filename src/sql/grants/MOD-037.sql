-- HUMAN-RUN. Grants for MOD-037: review, replace any <placeholder> role, and run on each environment after the module's migration.
-- Not part of the migrations; agents hold no grant rights.
GRANT SELECT ON Layercake.fact_paid_amount_no_event TO [<reporting_role>];
