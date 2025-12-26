#!/usr/bin/env bash

#Step1: Obtain SRA list
#####SraAccList.txt#####
#SRR11517241
#SRR10912445
#SRR10912446
########################

DIR=$(dirname $(readlink -f "${BASH_SOURCE[0]}"))
SraAccList=${DIR}/SraAccList.txt
sraDir=${DIR}/raw_data/sra
fqDir=${DIR}/raw_data/fastq
refDir=${DIR}/reference

mkdir -p "$sraDir" "$fqDir" "$refDir"

#Step2: SRA data download
cat ${SraAccList} | while read id; do
echo $id;
( nohup prefetch $id --max-size 200G & );
done

for i in `ls SRR*/*.sra`
do
( nohup mv $i ${sraDir} & );
done
#rm -r SRR*

#Step3 faster-dump sra2fastq
ls ${sraDir} | while read id; 
do
echo $id
nohup fasterq-dump -e 4 --split-files -O ${fqDir} ${sraDir}/$id &
done

#Step4 data-compress
ls ${fqDir} | while read id; 
do
echo $id;
(nohup gzip ${fqDir}/$id & ) ;
done

