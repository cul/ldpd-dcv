#!/bin/bash

# Set up symlinks if they don't exist.  The conditional checks ensure that this only runs if
# the volume is re-created.
[ ! -L /var/solr/dlc ] && ln -s /data/dlc /var/solr/dlc

# Create core from template
precreate-core dlc /template-cores/dlc

# Start solr
solr-foreground
