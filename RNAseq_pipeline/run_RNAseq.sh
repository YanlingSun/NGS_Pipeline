#!/usr/bin/env bash

# ==========================================================================
# RNA-seq Pipeline (Paired-end) 
# Dependence: FastQC, Trimmomatic, HISAT2, Samtools, Subread (featureCounts)
# ==========================================================================

# Set the PATH

speciesName=$1
THREADS=8

Trimmomatic=$HOME/software/Trimmomatic-0.39
DIR=$(dirname $(readlink -f "${BASH_SOURCE[0]}"))

SraAccList=${DIR}/SraAccList.txt
RNAseqPipe=${DIR}/scripts
sraDir=${DIR}/raw_data/sra
fqDir=${DIR}/raw_data/fastq
refDir=${DIR}/reference
resultsDir=${DIR}/results

REF=${refDir}/${speciesName}.fa
GTF=${refDir}/${speciesName}.gtf

qcDir=${resultsDir}/01-fastqc
trimDir=${resultsDir}/02-trimmed
alignDir=${resultsDir}/03-alignment
countDir=${resultsDir}/04-counts
tpmDir=${resultsDir}/05-tpm
tpmStDir=${tpmDir}/tpm.st
tmp1Dir=${tpmDir}/tpm1

mkdir -p "$resultsDir" "$qcDir" "$trimDir" "$alignDir" "$countDir" "$tpmDir" "$tpmStDir" "$tmp1Dir"

## 1.Quanlity control
# ============================ fastqc ======================================
for sample in `cat $SraAccList`
do
fastqc -t ${THREADS} -o ${qcDir} ${fqDir}/${sample}_1.fastq.gz ${fqDir}/${sample}_2.fastq.gz |& tee ${qcDir}/${sample}_fastqc.log
done

## 2.Trimming & Filtering
# ============================== Trimmomatic ===============================
cat $SraAccList | while read -r sample
do
java -jar ${Trimmomatic}/trimmomatic-0.39.jar PE -phred33 -threads ${THREADS} \
${fqDir}/${sample}_1.fastq.gz ${fqDir}/${sample}_2.fastq.gz \
${trimDir}/trimmed.${sample}_1.fastq.gz ${trimDir}/unpaired.${sample}_1.fastq.gz ${trimDir}/trimmed.${sample}_2.fastq.gz  ${trimDir}/unpaired.${sample}_2.fastq.gz \
ILLUMINACLIP:${Trimmomatic}/adapters/TruSeq3-PE.fa:2:30:10 \
SLIDINGWINDOW:5:20 LEADING:5 TRAILING:5 MINLEN:50
#rm -f ${trimDir}/unpaired.trim*
done

##3. Alignment
# ============================ Build HISAT2 Index ==========================
if [[ ! -f "${refDir}/${speciesName}_tran.1.ht2" ]]; then
    echo "Building HISAT2 transcriptome index..."
    extract_splice_sites.py ${GTF} > ${refDir}/${speciesName}.ss
    extract_exons.py ${GTF} > ${refDir}/${speciesName}.exon
    hisat2-build -p ${THREADS} --ss ${refDir}/${speciesName}.ss --exon ${refDir}/${speciesName}.exon ${REF} ${refDir}/${speciesName}_tran
fi
# ================================ Mapping =================================
cat $SraAccList | while read sample
do
hisat2 -p ${THREADS} --dta -x ${refDir}/${speciesName}_tran -1 ${trimDir}/trimmed.${sample}_1.fastq.gz -2 ${trimDir}/trimmed.${sample}_2.fastq.gz -S ${alignDir}/${sample}.sam 2>${alignDir}/log.${sample}
samtools sort -@ ${THREADS} -o ${alignDir}/${sample}.sorted.bam ${alignDir}/${sample}.sam
samtools index ${alignDir}/${sample}.sorted.bam
#rm $hisDir/${sample}.sam
done

##4.Count
# ============================ featureCounts ==============================
source activate R4
cat $SraAccList | while read sample
do
Rscript ${RNAseqPipe}/featurecounts.R -g ${GTF} -b ${alignDir}/${sample}.sorted.bam -o ${countDir}/${sample}
done
conda deactivate

##5.TPM standard and set lowTPM_to_0
# =========================== standard_tpm.pl =============================
cat $SraAccList | while read sample
do
perl ${RNAseqPipe}/standard_tpm.pl ${countDir}/${sample}.count ${tpmStDir}/${sample}.tpm.standard
perl ${RNAseqPipe}/set_lowTPM_to_0.pl --threshold 1 --log ${tpm1Dir}/log_TPM_1_to_0.${sample} ${tpmStDir}/${sample}.tpm.standard ${tpm1Dir}${sample}.tpm1
done
