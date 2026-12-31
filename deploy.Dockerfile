# Web preview container. The project archive is unzipped at build time so the repository keeps
# the exact source tree that was tested, including nested folders.
FROM mcr.microsoft.com/playwright:v1.66.0-noble

WORKDIR /app
COPY app.zip /app/app.zip
RUN (command -v unzip >/dev/null 2>&1 || (apt-get update && apt-get install -y --no-install-recommends unzip && rm -rf /var/lib/apt/lists/*)) \
 && unzip -q /app/app.zip -d /app \
 && rm /app/app.zip

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
ENV NODE_ENV=production
ENV PORT=8080

RUN npm install --omit=dev --no-audit --no-fund && npx playwright install chromium

EXPOSE 8080
CMD ["node", "web/server.mjs"]
