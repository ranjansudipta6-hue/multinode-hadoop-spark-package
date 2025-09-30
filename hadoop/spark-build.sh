#!/bin/bash

# Exit on error
set -e

SPARK_VERSION=3.5.7

# Download Spark source
wget https://dlcdn.apache.org/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}.tgz
tar xf spark-${SPARK_VERSION}.tgz
cd spark-${SPARK_VERSION}

# Build Spark with JDK 11
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64
./dev/make-distribution.sh --name hadoop3 --pip --r --tgz -Phadoop-3.4

# Copy built package
cp dist/spark-${SPARK_VERSION}-bin-hadoop3.tgz /packages/