FROM python:3.12-slim
# git is not decoration: dbt shells out to it for package installs and to stamp
# the run manifest, and `dbt debug` fails a check without it.
RUN apt-get update && apt-get install -y --no-install-recommends git \
 && rm -rf /var/lib/apt/lists/*
# dbt-trino accepts a range of dbt-core, so pin dbt-core too: unpinned, a fresh
# build resolves whatever is newest and stops matching the version measured.
RUN pip install --no-cache-dir "dbt-core==1.12.2" "dbt-trino==1.10.3"
WORKDIR /dbt
ENTRYPOINT ["dbt"]
