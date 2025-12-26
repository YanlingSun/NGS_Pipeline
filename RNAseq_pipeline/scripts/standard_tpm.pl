#!/usr/bin/env perl
# =============================================================================
# Script: standard_tpm.pl
# Description:Formats the second column (TPM values) of a tab-delimited file to four decimal places, keeping the first column (Gene ID) unchanged.
# Usage: perl $0 <input_file> <output_file>
# =============================================================================

use strict;
use warnings;
use autodie;
use Getopt::Long;

# Display usage information if incorrect number of arguments provided
my $usage = <<'END_USAGE';
Usage:
    perl standard_tpm.pl <input_file> <output_file>

    <input_file>   : Input TPM file (at least two columns: Gene_id <tab> TPM)
    <output_file>  : Output file with TPM values formatted to 4 decimal places

Example:
    perl standard_tpm.pl raw_tpm.txt tpm_standard.txt
END_USAGE

# Require exactly two arguments
die $usage unless @ARGV == 2;

my ($input_file, $output_file) = @ARGV;

# Check that the input file exists and is readable
die "Error: Input file '$input_file' not found or not readable!\n" 
    unless -r $input_file;

# Open input and output filehandles (autodie handles errors)
open my $in_fh,  '<', $input_file;
open my $out_fh, '>', $output_file;

# Write fixed header as the first line
print $out_fh "Gene_id\tTPM\n";

while (my $line = <$in_fh>) {
    chomp $line;
    my @fields = split /\t/, $line;
    
    # kip header rows (case-insensitive match for common gene ID headers)
    next if $fields[0] =~ /^(Gene_id|gene_id|GeneID|gene|ensembl.*)$/i;
    
    # Ensure at least two columns are present
    next unless @fields >= 2;
    
    my $gene_id = $fields[0];
    my $tpm     = $fields[3];
    
    # standardize TPM to exactly four decimal places
    my $formatted_tpm = sprintf "%.4f", $tpm;
    
    print $out_fh "$gene_id\t$formatted_tpm\n";
}

close $in_fh;
close $out_fh;

print "Success: TPM standardization completed!\n";
print "Input : $input_file\n";
print "Output: $output_file\n";
print "Standardized TPM values to 4 decimal places.\n";
