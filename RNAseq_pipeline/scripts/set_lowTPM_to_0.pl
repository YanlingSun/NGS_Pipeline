#!/usr/bin/env perl
# =============================================================================
# Script: set_lowTPM_to_0.pl
# Description: Reads a two-column tab-delimited file (Gene_id <tab> TPM),
#              sets TPM values below threshold to 0.0000,
#              formats all TPM to exactly 4 decimal places,
#              outputs result file with fixed header,
#              and appends detailed log to a log file.
# Usage: perl set_lowTPM_to_0.pl [--threshold 0.5|1] [--log logfile] <input> <output>
# =============================================================================

use strict;
use warnings;
use autodie qw(open close);
use Time::Piece;

# Default threshold (commonly used values: 0.5 or 1)
my $threshold = 1.0;
my $log_file  = "log_set_lowTPM_to_0";

# Usage message
my $usage = <<'END_USAGE';
Usage:
    perl set_lowTPM_to_0.pl [--threshold 0.5|1] [--log logfile] <input_file> <output_file>

Options:
    --threshold N    TPM threshold (default: 1.0). Values < N → 0.0000
                     Use --threshold 1    for strict filtering (TPM < 1 → 0.0000)
                     Use --threshold 0.5  for moderate filtering (TPM < 0.5 → 0.0000)
    --log FILE       Log file to append records (default: script.log in current dir)

Arguments:
    <input_file>     Input file (two columns: Gene_id <tab> TPM)
    <output_file>    Output file (with low TPM set to 0.0000 and fixed header)
Examples:
    perl set_lowTPM_to_0.pl --threshold 1 --log run.log all.tpm.txt tpm_strict.txt
    perl set_lowTPM_to_0.pl --threshold 0.5 all.tpm.txt tpm_moderate.txt
END_USAGE

# Parse options
while (@ARGV > 0 && $ARGV[0] =~ /^--/) {
    my $opt = shift @ARGV;
    if ($opt eq '--threshold') {
        die "Error: --threshold requires a positive number\n$usage" unless @ARGV;
        $threshold = shift @ARGV;
        die "Error: Threshold must be > 0\n" unless $threshold > 0;
        $threshold += 0;
    }
    elsif ($opt eq '--log') {
        die "Error: --log requires a filename\n$usage" unless @ARGV;
        $log_file = shift @ARGV;
    }
    else {
        die "Unknown option: $opt\n$usage";
    }
}

# Require exactly two file arguments
die $usage unless @ARGV == 2;

my ($input_file, $output_file) = @ARGV;

# Validate input file
die "Error: Input file '$input_file' not found or not readable.\n"
    unless -r $input_file;

# Open files
open my $in_fh,  '<', $input_file;
open my $out_fh, '>', $output_file;

# Open log file in append mode
open my $log_fh, '>>', $log_file;

# Generate timestamp
my $timestamp = localtime->strftime('%Y-%m-%d %H:%M:%S');

# Write log header
print $log_fh "=" x 60, "\n";
print $log_fh "[$timestamp] TPM Processing Started\n";
print $log_fh "Command   : $0 @ARGV\n";  # Record full command
print $log_fh "Input     : $input_file\n";
print $log_fh "Output    : $output_file\n";
print $log_fh "Threshold : TPM < $threshold → 0.0000\n";
print $log_fh "-" x 60, "\n";

# Write fixed header
print $out_fh "Gene_id\tTPM\n";

my $total_genes    = 0;
my $set_to_zero    = 0;
my $kept_positive  = 0;

while (my $line = <$in_fh>) {
    chomp $line;
    $total_genes++;

    my @fields = split /\t/, $line;

    # Require at least two columns
    next unless @fields >= 2;

    my $gene_id = $fields[0];
    my $tpm_str = $fields[1];

    # Validate TPM is numeric
    next unless $tpm_str =~ /^[\d.eE+-]+$/;
    my $tpm = $tpm_str + 0;

    # Apply threshold: TPM < threshold → set to 0
    if ($tpm < $threshold) {
        $tpm = 0.0000;
        $set_to_zero++;
    } else {
        $kept_positive++;
    }
    # Format all TPM values to exactly 4 decimal places
    my $formatted_tpm = sprintf "%.4f", $tpm;

    # Output (TPM as integer 0 or original with decimals)
    print $out_fh "$gene_id\t$formatted_tpm\n";
}

close $in_fh;
close $out_fh;

# Write summary to both screen and log
my $summary = <<END_SUM;
Success: Processing completed.
Input file        : $input_file
Output file       : $output_file
Threshold         : TPM < $threshold → 0.0000
Total genes       : $total_genes
Set to 0.0000     : $set_to_zero
Kept positive TPM : $kept_positive
All TPM formatted to 4 decimal places.
END_SUM

print $summary;
print $log_fh $summary;
print $log_fh "=" x 60, "\n\n";

close $log_fh;
