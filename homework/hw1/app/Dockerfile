FROM python:3.12-alpine
ARG VERSION
RUN test -n "$VERSION"
ENV VERSION=$VERSION
COPY app.py /app.py
USER 10001
EXPOSE 8080
CMD ["python", "-u", "/app.py"]
