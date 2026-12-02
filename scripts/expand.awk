BEGIN { FS = OFS = "\t" }
{
    print "year", $8, $3, $5
    count = split(tsv_decode($9), genres, ",")
    for (i in seen) delete seen[i]
    for (i = 1; i <= count; i++) {
        genre = trim(genres[i])
        if (genre != "" && !(genre in seen)) {
            print "genre", tsv_encode(genre), $3, 0
            seen[genre] = 1
        }
    }
    print "language", ($12 == "" ? "Unknown" : $12), $3, 0
    if ($10 != "") {
        rating = $10 + 0
        band = int(rating) "-" (rating == 10 ? 10 : int(rating) + 1)
        print "rating", band, $3, 0
        if ($3 > 0) {
            x = rating
            y = log($3) / log(10)
            rated++
            delta_x = x - mean_x
            delta_y = y - mean_y
            mean_x += delta_x / rated
            mean_y += delta_y / rated
            variance_x += delta_x * (x - mean_x)
            variance_y += delta_y * (y - mean_y)
            covariance += delta_x * (y - mean_y)
        } else zero_gross++
    }
}
END {
    print "rating_count=" (rated + 0) >> (run "/run_summary.txt")
    print "rating_zero_gross_excluded=" (zero_gross + 0) >> (run "/run_summary.txt")
    if (rated > 1 && variance_x > 0 && variance_y > 0)
        printf "rating_log_correlation=%.15g\n", covariance / sqrt(variance_x * variance_y) >> (run "/run_summary.txt")
    else print "rating_log_correlation=undefined" >> (run "/run_summary.txt")
}
