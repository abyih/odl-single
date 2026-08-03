FROM eclipse-temurin:21-jre-jammy

ARG ODL_VERSION=0.23.1
ARG ODL_URL=https://nexus.opendaylight.org/content/repositories/opendaylight.release/org/opendaylight/integration/karaf/${ODL_VERSION}/karaf-${ODL_VERSION}.tar.gz

# Install curl for downloading ODL
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl \
 && rm -rf /var/lib/apt/lists/*

# Download and extract ODL
WORKDIR /opt
RUN curl -fsSL "${ODL_URL}" -o odl.tar.gz \
 && tar -xzf odl.tar.gz \
 && mv "karaf-${ODL_VERSION}" odl \
 && rm odl.tar.gz

ENV ODL_HOME=/opt/odl
ENV PATH="${ODL_HOME}/bin:${PATH}"

# Auto-install required Karaf features on first boot
RUN sed -i '/^featuresBoot\s*=/ s/$/,odl-restconf-nb,odl-openflowplugin-flow-services-ui,odl-mdsal-distributed-datastore,odl-jolokia/' \
    ${ODL_HOME}/etc/org.apache.karaf.features.cfg


# Health check: wait for RESTCONF to become available
# ODL takes ~60-120s to fully start, so initial delay is generous
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
  CMD curl -sf -u admin:admin http://localhost:8181/rests/data/network-topology:network-topology?content=nonconfig || exit 1

# Ports:
#   6653  — OpenFlow southbound (Mininet/OVS connects here)
#   8181  — RESTCONF northbound (HTTP)
#   8101  — Karaf SSH console
EXPOSE 6653 8181 8101

CMD ["/opt/odl/bin/karaf", "server"]
