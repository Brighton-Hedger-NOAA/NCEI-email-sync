function exportNCEIToDrive() {
  var folderName = 'NCEI_Sync';
  var fileName = 'ncei_sync.json';

  var folders = DriveApp.getFoldersByName(folderName);
  var folder = folders.hasNext() ? folders.next() : DriveApp.createFolder(folderName);

  var query = 'after:2026/12/01 newer_than:7d (' +
    'subject:"data submission confirmation" OR ' +
    'subject:"NCEI acceptance confirmation"' +
  ')';

  var threads = GmailApp.search(query, 0, 50);
  var items = [];

  for (var i = 0; i < threads.length; i++) {
    var messages = threads[i].getMessages();
    for (var j = 0; j < messages.length; j++) {
      var msg = messages[j];
      var subject = msg.getSubject() || '';
      var body = msg.getPlainBody() || '';

      var refMatch = subject.match(/Reference ID\s*[:#\-]?\s*([A-Za-z0-9]+)/i) ||
        body.match(/Reference ID\s*[:#\-]?\s*([A-Za-z0-9]+)/i);

      if (!refMatch || !refMatch[1]) continue;

      var lowerSubj = subject.toLowerCase();
      var status = (lowerSubj.indexOf('acceptance confirmation') !== -1 ||
        lowerSubj.indexOf('online publication confirmation') !== -1)
        ? 'ACCEPTED'
        : 'SUBMITTED';

      var linkMatch = body.match(/https:\/\/www\.ncei\.noaa\.gov\/archive\/accession\/[A-Za-z0-9_\-\/]+/i);
      var emailDate = Utilities.formatDate(msg.getDate(), Session.getScriptTimeZone(), 'yyyy-MM-dd');

      items.push({
        s2n_id: refMatch[1].trim().toUpperCase(),
        status: status,
        accession_link: linkMatch ? linkMatch[0] : '',
        email_date: emailDate
      });
    }
  }

  items.sort(function(a, b) {
    if (a.status === b.status) return a.email_date.localeCompare(b.email_date);
    return a.status === 'SUBMITTED' ? -1 : 1;
  });

  var dataSet = { items: items };
  var jsonString = JSON.stringify(dataSet, null, 2);
  var files = folder.getFilesByName(fileName);

  if (files.hasNext()) {
    files.next().setContent(jsonString);
  } else {
    folder.createFile(fileName, jsonString, MimeType.PLAIN_TEXT);
  }
}

function createScheduledTrigger() {
  ScriptApp.newTrigger('exportNCEIToDrive')
    .timeBased()
    .everyDays(1)
    .atHour(2)
    .create();
}

function deleteAllTriggers() {
  var triggers = ScriptApp.getProjectTriggers();
  for (var i = 0; i < triggers.length; i++) {
    ScriptApp.deleteTrigger(triggers[i]);
  }
}
