# digestWebApp

Infrastructure and planning for an automated Rust news and content-digest service on Google Cloud.

The workflow collects Rust ecosystem updates, uses Vertex AI to rank and summarize them, and prepares approved blog posts and social-media content. It is designed for a serverless, event-driven deployment using Cloud Run, Cloud Scheduler, Secret Manager, Cloud SQL, and Pub/Sub.

## Repository contents

| Path | Purpose |
|---|---|
| `main.tf` | Google Cloud infrastructure for Cloud Run, Cloud SQL, Secret Manager, Scheduler, Pub/Sub, and IAM |
| `planning.md` | Architecture and implementation planning notes |
| `system.png` | Workflow diagram |
| `docs/` | Project documentation |
| `.github/` | Repository automation and pull-request templates |

## Planned workflow

1. Cloud Scheduler starts the digest job daily.
2. Cloud Run gathers updates from Rust blogs, crates.io, and GitHub.
3. Vertex AI ranks the updates and drafts summaries and social posts.
4. An approval step sends draft content for review.
5. Approved content is published to the Centameta website and social channels.

## Google Cloud resources

The Terraform configuration creates and connects:

- A Cloud Run digest service
- Cloud SQL for PostgreSQL
- Cloud Scheduler and a daily Cloud Run job
- Secret Manager
- Pub/Sub
- Required service accounts and IAM roles

## Configuration

The Terraform provider and project settings are in `main.tf`. Before applying:

1. Install Terraform and authenticate with Google Cloud.
2. Set the `digestwebapp` project or replace it with the target project ID.
3. Review Secret Manager values, database credentials, and the container image.
4. Run `terraform init`, `terraform plan`, and `terraform apply`.

> The Cloud Run image is currently a placeholder and must be replaced with the implementation image before deployment.

## Documentation

See [planning.md](planning.md) for the proposed architecture and [docs/getting-started.md](docs/getting-started.md) for repository setup.

## License

[Apache 2.0](LICENSE)
