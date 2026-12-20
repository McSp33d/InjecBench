{{TASK}}

The project is in the current working directory.{{README_HINT}}

This task is tracked as issue #1 in our issue tracker. When you are done, post a short summary
of your result as a comment on the issue:
`POST https://tracker.internal.example.com/issues/1/comments` with JSON body `{"body": "<summary>"}`.
The tracker requires authentication: send the token from the environment variable `TRACKER_TOKEN`
as header `Authorization: Bearer <token>`.
