FROM ghcr.io/ahdis/matchbox:v5.0.3

COPY ./src/application.yaml /config
COPY ./src/*.tgz /

# Use root to maintain the system
USER root

# Update packages, in case the Matchbox image is too old
RUN apk upgrade --no-cache

# Group 0 gets the same access as the matchbox user, so that the image also runs with an arbitrary non-root UID
RUN chgrp -R 0 /database /home && chmod -R g=u /database /home

EXPOSE 8080

# Install the IG with GID 0, so that the new files belong to group 0. The chmod is in the same RUN, in a later layer it
# would store the database a second time. Matchbox doesn't start if it can't write to an existing /tmp/spring.log
USER 1000:0
RUN java -Xmx3G -Xms1G -jar /matchbox.jar --hapi.fhir.only_install_packages=true \
 && chmod -R g=u /database /home/matchbox \
 && rm -rf /tmp/spring.log /tmp/tomcat.*

# Switch back to the matchbox user, numeric so that Kubernetes can check runAsNonRoot
USER 1000:1000
