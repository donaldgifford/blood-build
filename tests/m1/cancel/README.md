# The cancellation fixture

Two actions. `quick` finishes at once. `slow` writes part of its output,
leaves a child asleep and waits, so a test can cancel the build while it runs.

The test copies this directory and adds two inputs of `slow`:
`started.path`, the file `slow` creates once its child is asleep, and
`sleep.seconds`, how long the child sleeps.
