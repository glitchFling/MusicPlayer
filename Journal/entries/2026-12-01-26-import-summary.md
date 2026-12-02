# Batch import failure summary

Added a throwing SongLibrary import path while preserving the existing optional-return interfaces. File-picker imports collect each failed selection and optional ZIP handling also records failed entries. A scrollable summary appears after import progress ends. Successful songs still join the session.

The diff passed the whitespace check. No iOS runtime verification was performed. Resume with simulator type-checking for both app configurations and a mixed success/failure import check.
