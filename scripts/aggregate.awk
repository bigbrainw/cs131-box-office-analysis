BEGIN {
    FS = "\t"
    print "Year,Titles,Worldwide_Total,Worldwide_Average,Worldwide_Median,Domestic_Share_Average" > (run "/tables/yearly_summary.csv")
    print "Genre,Film_Attributions,Worldwide_Total,Worldwide_Average,Median_Worldwide" > (run "/tables/genre_summary.csv")
    print "Language,Titles,Worldwide_Total,Worldwide_Average" > (run "/tables/language_summary.csv")
    print "Rating_Band,Titles,Average_Worldwide,Median_Worldwide" > (run "/tables/rating_band_summary.csv")
}
{
    if (count && ($1 != group_type || $2 != label)) flush()
    group_type = $1
    label = $2
    values[++count] = $3 + 0
    total += $3
    domestic += $4
}
END { if (count) flush() }
function flush(    median, name, path) {
    median = count % 2 ? values[(count + 1) / 2] : (values[count / 2] + values[count / 2 + 1]) / 2
    name = csv_quote(tsv_decode(label))
    path = run "/tables/" group_type "_summary.csv"
    if (group_type == "year") path = run "/tables/yearly_summary.csv"
    if (group_type == "rating") path = run "/tables/rating_band_summary.csv"
    if (group_type == "year") printf "%s,%d,%.0f,%.2f,%.2f,%.2f\n", name, count, total, total/count, median, domestic/count >> path
    else if (group_type == "genre") printf "%s,%d,%.0f,%.2f,%.2f\n", name, count, total, total/count, median >> path
    else if (group_type == "language") printf "%s,%d,%.0f,%.2f\n", name, count, total, total/count >> path
    else printf "%s,%d,%.2f,%.2f\n", name, count, total/count, median >> path
    for (name in values) delete values[name]
    count = total = domestic = 0
}
