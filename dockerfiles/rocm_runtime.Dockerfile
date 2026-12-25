# This dockerfile is meant to serve as a rocm base image.  It registers the debian rocm package repository, and
# installs the rocm-dev package.

FROM ghcr.io/loong64/ubuntu:26.04
LABEL maintainer=dl.mlsedevops@amd.com

ARG VERSION=10.0.0
ARG AMDGPU_FAMILY=multi-arch
ARG RELEASE_TYPE=stable
ARG INSTALL_METHOD=packages

LABEL org.opencontainers.image.title="ROCm runtime (rocm-ai-docker-stack)" \
      org.opencontainers.image.description="Multi-arch ROCm user-space runtime; installed from pinned TheRock scripts." \
      org.opencontainers.image.version="${VERSION}" \
      com.amd.rocm.gpu-coverage="${AMDGPU_FAMILY}" \
      com.amd.rocm.install-method="${INSTALL_METHOD}" \
      com.amd.rocm.release-type="${RELEASE_TYPE}"

COPY staging/install_rocm_deps.sh staging/install_rocm_tarball.sh staging/install_rocm_packages.sh /tmp/
COPY scripts/smoke_rocm.sh /usr/local/bin/smoke_rocm.sh

RUN chmod +x /tmp/install_rocm_deps.sh && \
    /tmp/install_rocm_deps.sh

RUN chmod +x /tmp/install_rocm_tarball.sh /tmp/install_rocm_packages.sh && \
    if [ "${INSTALL_METHOD}" = "packages" ]; then \
        /tmp/install_rocm_packages.sh \
            "${VERSION}" \
            "${AMDGPU_FAMILY}" \
            "${RELEASE_TYPE}"; \
    else \
        /tmp/install_rocm_tarball.sh \
            "${VERSION}" \
            "${AMDGPU_FAMILY}" \
            "${RELEASE_TYPE}"; \
    fi && \
    chmod +x /usr/local/bin/smoke_rocm.sh && \
    rm -f /tmp/install_rocm_deps.sh /tmp/install_rocm_tarball.sh /tmp/install_rocm_packages.sh

ENV ROCM_PATH=/opt/rocm
ENV PATH=/opt/rocm/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

CMD ["/bin/bash"]
