FROM solr:9.8.1

WORKDIR /data

COPY ./setup-and-start.sh .

COPY --chown=solr:solr './solr_cores/dlc-solr-9' /template-cores/dlc
RUN echo 'name=dlc' > /template-cores/dlc/core.properties

CMD /bin/bash ./setup-and-start.sh
