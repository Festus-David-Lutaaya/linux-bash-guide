# Container image for readqc.
#   docker build -t readqc:1.0.0 .
#   docker run --rm -v "$PWD":/data readqc:1.0.0 /data/sample_01.fastq.gz
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends make \
    && rm -rf /var/lib/apt/lists/*

COPY . /opt/readqc
RUN make -C /opt/readqc install PREFIX=/usr/local

WORKDIR /data
ENTRYPOINT ["readqc"]
