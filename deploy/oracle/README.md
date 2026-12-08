# Rupee on Oracle Cloud Always Free ($0 a month)

Use this when you do not want a computer running at home. Oracle's Always Free
tier includes an Arm VM that is large enough for Rupee. The stack and the
Tailscale setup are the same as on the [home server](../home/README.md).

Always Free limits, from [Oracle's documentation](https://docs.oracle.com/iaas/Content/FreeTier/resourceref.htm)
as of December 2026:

| Resource       | Free allowance                                     | Rupee uses                      |
| -------------- | -------------------------------------------------- | ------------------------------- |
| Ampere A1 VM   | 2 OCPUs and 12 GB of memory in total               | One `VM.Standard.A1.Flex`, 2 OCPUs, 12 GB |
| Block storage  | 200 GB, boot and block volumes together            | A 100 GB boot volume            |
| Object storage | 20 GB, 50,000 requests a month                     | The restic backup repository    |

Oracle cut the A1 allowance from 4 OCPUs and 24 GB to 2 OCPUs and 12 GB in
June 2026, so older guides overstate it.

## Two things to know first

- **Idle VMs can be reclaimed.** Oracle may stop an Always Free VM whose CPU,
  network and memory use all stay under 20% for 7 days. A one-household
  Rupee is mostly idle. Many people avoid this by upgrading the account to
  Pay As You Go, which keeps the Always Free allowance; set a $1 budget alert
  if you do. Either way, keep off-site backups so a reclaimed VM costs
  nothing but a restore.
- **A1 capacity runs out.** Creating the VM can fail with "Out of capacity"
  in busy regions. Try another availability domain, or try again later. Your
  home region is fixed when you sign up, so pick one near you.

## Steps

1. Sign up at [cloud.oracle.com/free](https://cloud.oracle.com/free).
2. Create an instance: image **Ubuntu 24.04** (aarch64), shape
   **VM.Standard.A1.Flex** with 2 OCPUs and 12 GB, boot volume 100 GB.
   Add your SSH public key.
3. SSH in once with the public IP, then install Docker and Tailscale as in
   step 1 of the [home server guide](../home/README.md#steps), and run
   `sudo tailscale up --ssh`.
4. Close the public SSH port: in the VCN's security list, delete the ingress
   rule for port 22. From now on use `tailscale ssh ubuntu@<name>`. The VM
   then has no inbound ports open to the internet; Funnel dials out.
5. Follow steps 2 to 6 of the [home server guide](../home/README.md#steps).

## Backups in Oracle Object Storage

The 20 GB of object storage is enough for years of restic snapshots of one
household. It speaks the S3 protocol:

1. Create a bucket, for example `rupee-backups`, with the default
   Oracle-managed encryption. restic encrypts everything again before upload.
2. Under your user's profile, create a **Customer Secret Key**. It gives an
   access key and a secret.
3. In `rupee.env`:

   ```sh
   RESTIC_REPOSITORY=s3:https://<namespace>.compat.objectstorage.<region>.oraclecloud.com/rupee-backups/rupee
   AWS_ACCESS_KEY_ID=<access key>
   AWS_SECRET_ACCESS_KEY=<secret>
   AWS_DEFAULT_REGION=<region, e.g. us-ashburn-1>
   ```

   The namespace is on the tenancy details page.

A bucket in the same account as the VM does not survive the account being
closed. For a second copy outside Oracle, see [Free backups](../README.md#free-backups).
