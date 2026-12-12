document.addEventListener("turbolinks:load", function () {
  if (!App.notifications && document.querySelector("meta[name='push_notifications']")) {
    App.notifications = App.cable.subscriptions.create("NotificationsChannel", {
      received: function(data) {
        var el = '#notification-'+data.id;
        if(document.querySelectorAll(el).length) {
          var selected = document.querySelector(el).querySelector("input:checked");
          document.querySelector(el).outerHTML = data.notification;
          if (selected) {
            document.querySelector(el).querySelector("input[type=checkbox]").checked = true;
          }
        }
        var thread = document.querySelector('#notification-thread');
        if (thread && thread.getAttribute('data-id') == data.id) {
          document.querySelector('#thread-subject').innerHTML = data.subject;
        }

        Octobox.updateAllPinnedSearchCounts();
      }
    });
  }
});
