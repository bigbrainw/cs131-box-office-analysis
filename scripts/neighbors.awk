BEGIN { print "0\t0\t0" }
{
    sub(/\r$/, "")
    if (!pending) start = FNR
    record = pending ? record "\n" $0 : $0
    width = csv_parse(record, field)
    pending = width == -2
    if (pending) next
    if (previous_start) print previous_start "\t" field[8] "\t" field[1]
    previous_start = start
}
