/* html/js/teamselect.js — vanilla-JS team-select bridge */
(function () {
    'use strict';

    var root = document.getElementById('teamselect');
    var cardsEl = document.getElementById('ts-cards');
    var errorEl = document.getElementById('ts-error');

    var RESOURCE = (typeof GetParentResourceName === 'function')
        ? GetParentResourceName()
        : 'wx_dominion';

    function post(endpoint, data) {
        return fetch('https://' + RESOURCE + '/' + endpoint, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(data || {}),
        }).catch(function () { /* ignore */ });
    }

    function rgb(c) {
        return 'rgb(' + c[0] + ',' + c[1] + ',' + c[2] + ')';
    }
    function rgba(c, a) {
        return 'rgba(' + c[0] + ',' + c[1] + ',' + c[2] + ',' + a + ')';
    }

    function render(teams, counts) {
        cardsEl.innerHTML = '';
        (teams || []).forEach(function (t) {
            var count = (counts && counts[t.key] != null) ? counts[t.key] : 0;

            var card = document.createElement('div');
            card.className = 'ts-card';
            card.style.setProperty('--team-color', rgb(t.color));
            card.style.setProperty('--team-glow', rgba(t.color, 0.55));

            var label = document.createElement('div');
            label.className = 'ts-card-label';
            label.textContent = t.label;

            var cnt = document.createElement('div');
            cnt.className = 'ts-card-count';
            cnt.innerHTML = '<b>' + count + '</b><br>players';

            card.appendChild(label);
            card.appendChild(cnt);

            card.addEventListener('click', function () {
                clearError();
                post('selectTeam', { team: t.key });
            });

            cardsEl.appendChild(card);
        });
    }

    function show() { root.classList.remove('hidden'); }
    function hide() { root.classList.add('hidden'); clearError(); }

    function clearError() {
        errorEl.classList.add('hidden');
        errorEl.textContent = '';
    }

    function showError(reason) {
        var msg = 'Unable to join that team.';
        if (!reason) { /* keep default */ }
        else if (reason === 'unbalanced') msg = 'That team is full — pick a smaller team to keep things balanced.';
        else if (reason === 'warzone_locked') msg = 'You cannot switch teams during an active Warzone.';
        else if (reason === 'invalid_team') msg = 'Invalid team.';
        else if (reason.indexOf('cooldown:') === 0) {
            msg = 'Switch on cooldown — wait ' + reason.split(':')[1] + 's.';
        }
        errorEl.textContent = msg;
        errorEl.classList.remove('hidden');
    }

    window.addEventListener('message', function (e) {
        var d = e.data || {};
        if (d.action === 'teamselect') {
            var p = d.payload || {};
            if (p.open) {
                if (p.teams) render(p.teams, p.counts);
                show();
            } else {
                hide();
            }
        } else if (d.action === 'teamselectError') {
            showError((d.payload || {}).reason);
        }
    });
})();
