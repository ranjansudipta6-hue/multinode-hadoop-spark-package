#!/bin/bash
set -e

# Source environment files and export critical variables
sour                          export JAVA_HOME=$JAVA_HOME && \
                          export HADOOP_HOME=$HADOOP_HOME && \
                          export SPARK_HOME=$SPARK_HOME && \
                          export PATH=$PATH && \
                          export HADOOP_OPTS='--add-opens=java.base/java.lang=ALL-UNNAMED --add-opens=java.base/java.util=ALL-UNNAMED --add-opens=java.base/java.util.concurrent=ALL-UNNAMED --add-opens=java.base/java.net=ALL-UNNAMED' && \
                          $HADOOP_HOME/bin/hdfs namenode -format -force && \
                          $HADOOP_HOME/sbin/start-dfs.sh && \
                          $HADOOP_HOME/sbin/start-yarn.sh && \
                          $SPARK_HOME/sbin/start-master.sh"profil                          export JAVA_HOME=$JAVA_HOME && \
                          export HADOOP_HOME=$HADOOP_HOME && \
                          export SPARK_HOME=$SPARK_HOME && \
                          export PATH=$PATH && \
                          export HADOOP_OPTS='--add-opens=java.base/java.lang=ALL-UNNAMED --add-opens=java.base/java.util=ALL-UNNAMED --add-opens=java.base/java.util.concurrent=ALL-UNNAMED --add-opens=java.base/java.net=ALL-UNNAMED' && \
                          $HADOOP_HOME/sbin/hadoop-daemon.sh start datanode && \
                          $HADOOP_HOME/sbin/yarn-daemon.sh start nodemanager && \
                          $SPARK_HOME/sbin/start-worker.sh spark://master:7077"e /home/hadoop/.bashrc

# Set critical environment variables
JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64
HADOOP_HOME=/opt/hadoop
SPARK_HOME=/opt/spark
PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SPARK_HOME/bin:$PATH

# Export variables
export JAVA_HOME
export HADOOP_HOME
export SPARK_HOME
export PATH

# Debug directory structure
echo "Checking directories:"
ls -la /opt
ls -la /opt/hadoop || echo "Hadoop directory not found"
ls -la /opt/hadoop/bin || echo "Hadoop bin directory not found"

# Create Hadoop env file to ensure variables are available to Hadoop
echo "Creating hadoop-env.sh..."
mkdir -p /opt/hadoop/etc/hadoop
cat > /opt/hadoop/etc/hadoop/hadoop-env.sh << EOL
export JAVA_HOME=$JAVA_HOME
export HADOOP_HOME=$HADOOP_HOME
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export YARN_OPTS="--add-opens=java.base/java.lang=ALL-UNNAMED --add-opens=java.base/java.util=ALL-UNNAMED --add-opens=java.base/java.util.concurrent=ALL-UNNAMED --add-opens=java.base/java.net=ALL-UNNAMED"
EOL

# Create necessary Spark directories with correct permissions
mkdir -p $SPARK_HOME/logs
chown -R hadoop:hadoop $SPARK_HOME/logs
chmod -R 755 $SPARK_HOME/logs

# Set role
ROLE=${SERVICE_ROLE:-$ROLE}

# Verify environment
echo "Checking environment:"
echo "JAVA_HOME: $JAVA_HOME"
echo "HADOOP_HOME: $HADOOP_HOME"
echo "SPARK_HOME: $SPARK_HOME"
java -version

# Ensure HDFS directories have correct ownership
sudo chown -R hadoop:hadoop /hadoop

# SSH config is now done in the Dockerfile to avoid permission issues

# Create SSH directory structure
mkdir -p /home/hadoop/.ssh

chmod 700 /home/hadoop/.ssh

if [ ! -f /home/hadoop/.ssh/id_rsa ]; then
    sudo -u hadoop ssh-keygen -t rsa -N "" -f /home/hadoop/.ssh/id_rsa
    cat /home/hadoop/.ssh/id_rsa.pub >> /home/hadoop/.ssh/authorized_keys
fi

chmod 600 /home/hadoop/.ssh/authorized_keys
chown -R hadoop:hadoop /home/hadoop/.ssh

# Generate and start SSH
sudo ssh-keygen -A
sudo /usr/sbin/sshd

if [ "$SERVICE_ROLE" = "master" ] || [ "$ROLE" = "master" ]; then
  echo "Starting HDFS namenode and YARN resource manager"
  
  # Export environment variables for Hadoop user
  sudo -Eu hadoop bash -c "export JAVA_HOME=$JAVA_HOME && \
                          export HADOOP_HOME=$HADOOP_HOME && \
                          export SPARK_HOME=$SPARK_HOME && \
                          export PATH=$PATH && \
                          $HADOOP_HOME/bin/hdfs namenode -format -force && \
                          $HADOOP_HOME/sbin/start-dfs.sh && \
                          $HADOOP_HOME/sbin/start-yarn.sh && \
                          $SPARK_HOME/sbin/start-master.sh"

  tail -f /opt/hadoop/logs/* || sleep infinity
else
  echo "Starting datanode, nodemanager and spark worker"
  
  # Clean up data directories to avoid cluster ID mismatch
  echo "Cleaning up data directories..."
  rm -rf /hadoop/dfs/data/*
  mkdir -p /hadoop/dfs/data
  chown -R hadoop:hadoop /hadoop/dfs/data
  
  # Export environment variables for Hadoop user
  sudo -Eu hadoop bash -c "export JAVA_HOME=$JAVA_HOME && \
                          export HADOOP_HOME=$HADOOP_HOME && \
                          export SPARK_HOME=$SPARK_HOME && \
                          export PATH=$PATH && \
                          $HADOOP_HOME/sbin/hadoop-daemon.sh start datanode && \
                          $HADOOP_HOME/sbin/yarn-daemon.sh start nodemanager && \
                          $SPARK_HOME/sbin/start-worker.sh spark://master:7077"

  tail -f /opt/hadoop/logs/* || sleep infinity
fi
