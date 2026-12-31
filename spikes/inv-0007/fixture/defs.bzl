"""A rule whose only action is a file write, which has no command line to replay."""

def _written_impl(ctx):
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(out, ctx.attr.content)
    return [DefaultInfo(files = depset([out]))]

written = rule(
    implementation = _written_impl,
    attrs = {"content": attr.string()},
)
