# Automatic upload to internal testing

The **Play upload** workflow sends the signed bundle of a GitHub release to the Google Play **internal testing** track. It never touches closed testing or production. Sign-in uses Workload Identity Federation, so no Google key is stored anywhere.

- Repo: `nikhil914/slip-out`
- Package: `com.redbrickdev.slipout`

## When it runs

- After the Release workflow publishes a new `release` build. It is skipped while the variables below are missing, and for a release that already existed.
- By hand: Actions > **Play upload** > **Run workflow** with the tag, for example `v1.4.0`. It uses the bundle attached to that release and builds nothing. Use this for older releases and after a failed upload.

Play rejects a version code it has already received, so every upload needs a higher version.

Release notes for testers come from `docs/release-notes/play/v<version>.txt`, 500 characters at most. Without that file the upload has no notes.

## Setup

The Google Cloud project, the `github` identity pool and the `play-upload` service account are shared with the other apps.

1. Google Cloud: the `play-apps` provider in the `github` pool must accept this repository, and the service account needs a binding for it:

   ```sh
   PROJECT_ID=<project id>
   PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')
   gcloud iam service-accounts add-iam-policy-binding "play-upload@$PROJECT_ID.iam.gserviceaccount.com" \
     --project="$PROJECT_ID" --role=roles/iam.workloadIdentityUser --condition=None \
     --member="principalSet://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/github/attribute.repository/nikhil914/slip-out"
   ```

2. Play Console > Users and permissions > the service account > App permissions: add Slip Out and allow **Release apps to testing tracks**.
3. GitHub > Settings > Secrets and variables > Actions > **Variables**:

   | Variable | Value |
   | --- | --- |
   | `GCP_WORKLOAD_IDENTITY_PROVIDER` | The provider's full name, ending in `/providers/play-apps` |
   | `PLAY_SERVICE_ACCOUNT` | The service account email |
