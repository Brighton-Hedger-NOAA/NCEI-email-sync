# NCEI-email-sync

This repository outlines an automated workflow for monitoring NCEI email confirmations and sending matching records to an Oracle ORDS endpoint for database status updates. It includes a Google Apps Script and supporting sync scripts.

![NCEI email workflow diagram](<images/NCEI%20Email%20Automation%20Pipeline.png>)

## Repository contents

- `scripts/NCEI_Email_Export.gs` – Google Apps Script for Gmail and Drive processing.
- `scripts/Sync-NCEI-To-APEX.ps1` – optional PowerShell client that posts the exported records to ORDS when a local bridge is needed.
- `scripts/ords-handler.sql` – example Oracle ORDS handler pattern without private database details.
- `.env.example` – local template for ORDS and file-path settings.

## Suggested implementation path

1. Add the Apps Script to Google Workspace.
2. Configure the recurring trigger in Apps Script for the Gmail check.
3. If your Oracle environment is directly reachable, let the Apps Script call ORDS directly.
4. If the Oracle environment is private or isolated, set up a Windows Task Scheduler entry on a workstation that can reach both Google Drive and the internal Oracle system.
5. Deploy the ORDS endpoint into your Oracle environment.
6. Create your local `.env` values and validate the PowerShell sync from a test folder if you use that bridge.
7. Map the incoming records into your local Oracle table logic and APEX workflow.

## Google Apps Script setup

1. Open Google Apps Script and create a new project.
2. Paste the contents of `scripts/NCEI_Email_Export.gs` into the script editor.
3. Enable the Gmail and Drive services in Apps Script.
4. Set the script to run on a time-driven trigger such as hourly or daily.
5. The script writes a `ncei_sync.json` file into a folder named `NCEI_Sync` in Google Drive.
6. If your Oracle environment is private or restricted, use the PowerShell script on a workstation that can reach both Google Drive and the Oracle system.

### Email matching used by the script

The script is tuned to the email subjects used by NCEI:

- `data submission confirmation`
- `NCEI acceptance confirmation`

It extracts the `Reference ID`, normalizes status to `SUBMITTED` or `ACCEPTED`, and keeps the accession URL when present.

## PowerShell sync setup

This step is optional. It is useful when Google Apps Script cannot reach the Oracle environment directly because of firewall, VPN, or private-network restrictions.

1. Copy `.env.example` to a local `.env` file.
2. Update the values for:
   - `ORDS_BASE_URL`
   - `ORDS_ENDPOINT`
   - `ORDS_API_KEY` (if your ORDS endpoint requires it)
   - `ORDS_API_KEY_HEADER`
   - `JSON_PATH`
3. Run the sync script:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Sync-NCEI-To-APEX.ps1
```

## Oracle / APEX integration

This workflow assumes the target Oracle table already exists in the deployment environment and that you will map the incoming records into your local table structure.

The record set sent to ORDS looks like this:

```json
{
  "items": [
    {
      "s2n_id": "ABC123",
      "status": "SUBMITTED",
      "accession_link": "https://www.ncei.noaa.gov/archive/accession/ABC123",
      "email_date": "2026-12-17"
    }
  ]
}
```

## Licensing

This project is licensed under the Department of Commerce software notice below:

> Software code created by U.S. Government employees is not subject to copyright in the United States (17 U.S.C. §105). The United States/Department of Commerce reserve all rights to seek and obtain copyright protection in countries other than the United States for Software authored in its entirety by the Department of Commerce. To this end, the Department of Commerce hereby grants to Recipient a royalty-free, nonexclusive license to use, copy, and create derivative works of the Software outside of the United States.

See the [LICENSE](LICENSE) file for the full text.

