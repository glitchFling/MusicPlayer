# Standalone framework CI

Added simulator build coverage for the six standalone Swift packages, each built by scheme in its package directory with separate DerivedData. This verifies the module dependency and linking configuration missed by the flattened app's type-check.

Pushed review snapshot 36a675454cbc9f01802da3c2ff16fce32be11439 with the isolated CI addition and the DeBlytes staging change. Whitespace checks passed. No release or user branch changes were made.

Next: inspect both flattened add-on and standalone package logs. If a package scheme or dependency fails, fix that exact package first.
