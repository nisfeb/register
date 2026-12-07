::  register: sign-up and backoffice for the Baby Steps Camino.
::  docs/superpowers/specs/2026-09-17-register-design.md
::
::  The tree this nexus owns (every persistent path has a row in +on-load):
::    /main.sig            the writer: every mutation goes through it
::    /web.sig             binds /apps/register; one fiber per request
::    /requests/<id>       the ephemeral request fibers
::    /regs/<rid>          one registration       [/register %reg], retention on
::    /intents/<id>        one pilgrim in spirit  [/register %intent], retention on
::    /sigs/<rid>          a party's signatures, a JSON array only ever
::                         appended to, retention on
::    /settings.json       the event: fees, caps, window, providers
::    /copy.json           every string the pilgrim reads
::    /counts.json         actual counts per day per activity
::    /beacon/rev          the change beacon, nested so it streams
::    /tr/last  /tr/log    the last writer outcome, the audit ring of 2000
::    the three pages and the manifests laid fresh on every load, not %fall
::    the PWA assets (sw.js, manifest.json, the two icons) the same way
::    the waiver PDF, its two page images and pdf-lib the same way
::
::  ROADS ARE NEXUS-RELATIVE. A desk-installed app cannot learn its own
::  absolute path, so every road is [%| up lane], where up is the number
::  of steps from the calling fiber to the nexus root: 0 for the writer
::  and the binder, 1 for a request fiber at /requests/<id>.
::
::  THE WRITER MUST NOT CRASH. +rise-wait restarts a failed process by
::  consuming the next poke without processing it, so every refusal is a
::  branch that returns cleanly and writes /tr/last.
::
::  WHO MAY WRITE. Only this ship's own request fibers poke the writer,
::  and they set `by` honestly: 'pilgrim' for the public routes, 'admin'
::  for the owner's. A foreign ship is refused at the top of +apply.
::
/<  reg   /lib/register.hoon
/<  hut     /lib/register-http.hoon
/<  stripe  /lib/register-stripe.hoon
/<  resend  /lib/register-mail.hoon
/&  icon  icon.svg
/&  public-html  public.html
/&  public-css   public.css
/&  public-js    public.js
/&  admin-html   admin.html
/&  admin-css    admin.css
/&  admin-js     admin.js
/&  checkin-html  checkin.html
/&  checkin-css   checkin.css
/&  checkin-js    checkin.js
/&  sw-js         sw.js
/&  manifest-json  manifest.json
/&  logo      logo.png
/&  favicon   favicon.png
/&  icon-192  icon-192.png
/&  icon-512  icon-512.png
/&  waiver-pdf  waiver.pdf
/&  waiver-1    waiver-1.png
/&  waiver-2    waiver-2.png
/&  pdf-lib     pdf-lib.min.js
=<  ^-  nexus:nexus
    |%
    ++  on-load
      |=  =ball:tarball
      ^-  bole:tarball
      =/  tile=json
        %-  pairs:enjs:format
        :~  title+s+'Register'
            info+s+'Baby Steps Camino sign-up and backoffice'
            color+s+'#b70000'
            image+s+'/grubbery/tiles/icon/register'
            href+s+'/apps/register/'
            kind+s+'app'
        ==
      =/  link=json
        (pairs:enjs:format ~[['name' s+'register'] ['description' s+'Baby Steps Camino registration']])
      %+  spin:loader  ball
      :~  (manifest:loader 0)
          [%over %& [/ %'tile.json'] [[/ %json] tile]]
          [%over %& [/ %'link.json'] [[/ %json] link]]
          [%over %& [/ %'weir.json'] [[/ %json] weir-json]]
          [%over %& [/ %'icon.svg'] [[/ %mime] icon]]
          [%over %& [/ %'public.html'] [[/ %mime] public-html]]
          [%over %& [/ %'public.css'] [[/ %mime] public-css]]
          [%over %& [/ %'public.js'] [[/ %mime] public-js]]
          [%over %& [/ %'admin.html'] [[/ %mime] admin-html]]
          [%over %& [/ %'admin.css'] [[/ %mime] admin-css]]
          [%over %& [/ %'admin.js'] [[/ %mime] admin-js]]
          [%over %& [/ %'checkin.html'] [[/ %mime] checkin-html]]
          [%over %& [/ %'checkin.css'] [[/ %mime] checkin-css]]
          [%over %& [/ %'checkin.js'] [[/ %mime] checkin-js]]
          [%over %& [/ %'sw.js'] [[/ %mime] sw-js]]
          [%over %& [/ %'manifest.json'] [[/ %mime] manifest-json]]
          [%over %& [/ %'logo.png'] [[/ %mime] logo]]
          [%over %& [/ %'favicon.png'] [[/ %mime] favicon]]
          [%over %& [/ %'icon-192.png'] [[/ %mime] icon-192]]
          [%over %& [/ %'icon-512.png'] [[/ %mime] icon-512]]
          [%over %& [/ %'waiver.pdf'] [[/ %mime] waiver-pdf]]
          [%over %& [/ %'waiver-1.png'] [[/ %mime] waiver-1]]
          [%over %& [/ %'waiver-2.png'] [[/ %mime] waiver-2]]
          [%over %& [/ %'pdf-lib.min.js'] [[/ %mime] pdf-lib]]
          [%fall %& [/ %'main.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'web.sig'] [[/ %sig] ~]]
          [%fall %| /requests empty-dir:loader]
          [%fall %| /regs empty-dir:loader]
          [%fall %| /intents empty-dir:loader]
          [%fall %| /sigs empty-dir:loader]
          [%fall %| /tr empty-dir:loader]
          [%fall %| /beacon empty-dir:loader]
          [%fall %& [/ %'settings.json'] [[/ %json] starter-settings:reg]]
          [%fall %& [/ %'copy.json'] [[/ %json] starter-copy:reg]]
          [%fall %& [/ %'counts.json'] [[/ %json] [%o ~]]]
          [%fall %& [/beacon %rev] [[/ %json] (numb:enjs:format 0)]]
          [%fall %& [/tr %last] [[/ %json] [%o ~]]]
          [%fall %& [/tr %log] [[/ %json] [%a ~]]]
      ==
    ::
    ++  on-file
      |=  [=rail:tarball =blot:tarball]
      ^-  spool:fiber:nexus
      |=  =prod:fiber:nexus
      =/  m  (fiber:fiber:nexus ,~)
      ^-  process:fiber:nexus
      ?+    rail  stay:m
          ::  the writer. It reaches nothing at rise: a jailed install
          ::  would have every bowl poke vetoed.
          [~ %'main.sig']
        ;<  ~  bind:m  (rise-wait:io prod "%register writer: failed")
        |-
        ;<  [=from:fiber:nexus =sage:tarball]  bind:m  take-poke-from:io
        ;<  changed=?  bind:m  (apply from sage)
        ;<  ~  bind:m  ?.(changed (pure:m ~) bump-beacon)
        $
          ::  the HTTP binder. bind-http-self is veto-tolerant: jailed,
          ::  it logs and waits; the approval reload binds for real.
          [~ %'web.sig']
        ;<  ~  bind:m  (rise-wait:io prod "%register web: failed")
        ;<  ~  bind:m  (bind-http-self:io [~ /apps/register])
        http-dispatch:io
          ::  one ephemeral fiber per in-flight request
          [[%requests ~] @]
        ;<  ~  bind:m  (rise-wait:io prod "%register request: failed")
        (handle-request name.rail)
      ==
    --
|%
::  ==  roads
::
++  rf  |=([up=@ud p=path n=@ta] ^-(road:tarball [%| up [%& p n]]))
++  rv  |=([up=@ud p=path] ^-(road:tarball [%| up [%| p]]))
++  srv  http-res:io
::  ==  the ask
::
++  weir-json
  ^-  json
  =/  line  |=([r=@t w=@t] `json`(pairs:enjs:format ~[['road' s+r] ['why' s+w]]))
  %-  pairs:enjs:format
  :~  :-  'poke'
      :-  %a
      :~  (line '/sys/bowl.sig' 'read the clock and the name of this ship')
          (line '/sys/eyre/' 'serve the sign-up page, the backoffice and the check-in app at /apps/register')
          (line '/sys/iris/' 'ask Stripe to take a payment and Resend to send a pilgrim their link. Refuse this and the app stays in stub mode: it takes registrations but no money and sends no mail')
          (line '/sys/behn/' 'give up on a call to Stripe or Resend after two minutes instead of waiting forever. Refuse this and an outbound call can leave a pilgrim on a spinner')
      ==
      :-  'peek'
      :-  %a
      :~  (line '/sys/link/' 'find where this app is installed, so the page can address its own writer')
      ==
      ['make' a+~]
  ==
::  ==  the writer
::
::  +apply: one op from a poke. Answers whether the tree changed.
::
++  apply
  |=  [=from:fiber:nexus =sage:tarball]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  =/  src=(unit @p)  (get-poke-src:io from)
  ?.  ?|(?=(~ src) =(our u.src))
    (refuse 'poke' 'a foreign ship may not write here')
  ::  a restore comes as a noun, not as JSON: a whole bundle in one poke
  ?:  =([/register %bundle] p.sage)  (do-restore q.q.sage)
  ?.  =([/ %json] p.sage)  (refuse 'poke' 'not json')
  =/  jon=json  (fall (mole |.(!<(json q.sage))) ~)
  =/  op=@t  (gs:reg jon 'op')
  ?:  =('save-draft' op)  (do-save-draft jon)
  ?:  =('submit' op)  (do-submit jon)
  ?:  =('edit' op)  (do-edit jon)
  ?:  =('cancel' op)  (do-cancel jon)
  ?:  =('advance' op)  (do-advance jon)
  ?:  =('ask-assist' op)  (do-ask-assist jon)
  ?:  =('promote' op)  (do-promote jon)
  ?:  =('assist' op)  (do-assist jon)
  ?:  =('fee-due' op)  (do-fee-due jon)
  ?:  =('note' op)  (do-note jon)
  ?:  =('pay' op)  (do-pay jon)
  ?:  =('set-waiver' op)  (do-set-waiver jon)
  ?:  =('refund' op)  (do-refund jon)
  ?:  =('exempt' op)  (do-exempt jon)
  ?:  =('reinstate' op)  (do-reinstate jon)
  ?:  =('set-notes' op)  (do-set-notes jon)
  ?:  =('add' op)  (do-add jon)
  ?:  =('checkin' op)  (do-checkin jon)
  ?:  =('sign' op)  (do-sign jon)
  ::  a barrier changes nothing: the writer takes one poke at a time, so
  ::  its taking this one means every poke sent before it has applied
  ?:  =('barrier' op)  (pure:m |)
  ?:  =('mail-sent' op)  (do-mail-sent jon)
  ?:  =('set-settings' op)  (do-set-doc %'settings.json' 'set-settings' jon)
  ?:  =('set-copy' op)  (do-set-doc %'copy.json' 'set-copy' jon)
  ?:  =('set-copy-key' op)  (do-set-copy-key jon)
  ?:  =('set-owed' op)  (do-set-owed jon)
  ?:  =('set-counts' op)  (do-set-doc %'counts.json' 'set-counts' jon)
  ?:  =('intent-add' op)  (do-intent-add jon)
  ?:  =('intent-set' op)  (do-intent-set jon)
  (refuse op 'unknown op')
::  +refuse: a refusal that leaves the writer standing
::
++  refuse
  |=  [op=@t why=@t]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ~  bind:m  (note-rid op | why '' '')
  (pure:m |)
::  +trail-entry: one audit row
::
++  trail-entry
  |=  [op=@t ok=? why=@t by=@t rid=@t now=@da]
  ^-  json
  %-  pairs:enjs:format
  :~  ['op' s+op]  ['ok' b+ok]  ['why' s+why]  ['by' s+by]  ['rid' s+rid]  ['at' (en-time:reg now)]
  ==
::  +note-rid: the last writer outcome at /tr/last, and the audit ring
::  at /tr/log (the last 2000). Fiber prints reach only the raw console;
::  a grub is readable by every tool.
::
++  note-rid
  |=  [op=@t ok=? why=@t by=@t rid=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  entry=json  (trail-entry op ok why by rid now)
  ;<  ~  bind:m  (over:io (rf 0 /tr %last) [[/ %json] entry])
  ;<  log=json  bind:m  (read-json (rf 0 /tr %log))
  (over:io (rf 0 /tr %log) [[/ %json] (ring:reg log entry max-log:reg)])
::  +bump-beacon: the change beacon moves once per op that changed the
::  tree. Milliseconds since 1970, so a browser keeps it exact.
::
++  bump-beacon
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  ms=@ud  ?:((lth now ~1970.1.1) 0 (div (mul 1.000 (sub now ~1970.1.1)) ~s1))
  (over:io (rf 0 /beacon %rev) [[/ %json] (numb:enjs:format ms)])
::  +by-of: who a poke says acted, capped
::
++  by-of
  |=  jon=json
  ^-  @t
  =/  b=@t  (gs:reg jon 'by')
  ?:  =('' b)  'pilgrim'
  (end [3 max-by:reg] b)
::  +rid-of: the registration a poke names, or '' when it is not a rid
::
++  rid-of
  |=  jon=json
  ^-  @ta
  =/  r=@t  (gs:reg jon 'rid')
  ?:((ok-rid:reg r) `@ta`r %$)
::  +do-save-draft: a fresh draft, or the fields of an existing one.
::  An autosave is not an audit event; only a fresh draft is noted.
::
++  do-save-draft
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ?:  =('' rid)  (refuse 'save-draft' 'rid: bad')
  =/  got  (de-input:reg (gj:reg jon 'input') |)
  ?:  ?=(%| -.got)  (refuse 'save-draft' p.got)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur
    =/  r=reg:reg  (new-reg:reg rid (gs:reg jon 'token') %web p.got now)
    ;<  ~  bind:m  (write-reg 0 r &)
    ;<  ~  bind:m  (note-rid 'save-draft' & 'new' 'pilgrim' rid)
    (pure:m &)
  ?.  =(%draft status.u.cur)  (refuse 'save-draft' 'not a draft')
  =/  r=reg:reg  (with-input:reg u.cur p.got)
  ;<  ~  bind:m  (write-reg 0 r(updated now) |)
  ::  the tree changed, but the beacon is for the organizers' screens:
  ::  a keystroke on a draft is not worth every open backoffice
  ::  refetching the whole roster. The minute timer catches it.
  (pure:m |)
::  +do-submit: the form becomes a held registration or a wait list row.
::  The caps are checked here, against the tree as it is at this
::  moment, so two submits for the last spot cannot both hold it.
::
++  do-submit
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ?:  =('' rid)  (refuse 'submit' 'rid: bad')
  =/  got  (de-input:reg (gj:reg jon 'input') &)
  ?:  ?=(%| -.got)  (refuse 'submit' p.got)
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 0)
  ?.  (window-open:reg s now)  (refuse 'submit' 'closed')
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?:  ?&  ?=(^ cur)
          !=(%draft status.u.cur)
      ==
    (refuse 'submit' 'already submitted')
  =/  base=reg:reg
    ?~  cur  (new-reg:reg rid (gs:reg jon 'token') %web p.got now)
    (with-input:reg u.cur p.got)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 0)
  =/  dup=(unit reg:reg)  (dup-of regs email.contact.base rid)
  ?^  dup  (refuse 'submit' 'email: already registered')
  =/  c=counts:reg  (tally:reg s regs now)
  =/  sold=(unit @t)  (socials-ok:reg s c people.base ~)
  ?^  sold  (refuse 'submit' u.sold)
  =/  to=@tas  (decide-submit:reg s c track.base people.base)
  =/  r=reg:reg
    ?:  =(%waitlist to)
      (set-status:reg base(position +(waitlist.c)) %waitlist 'pilgrim' 'submitted, wait listed' now)
    (set-status:reg base %waiver 'pilgrim' 'submitted' now)
  ;<  ~  bind:m  (write-reg 0 r ?=(~ cur))
  ;<  ~  bind:m  (note-rid 'submit' & to 'pilgrim' rid)
  (pure:m &)
::  +do-edit: the fields of an active registration, by the pilgrim or
::  an organizer. The route checked the cutoff and the room.
::
++  do-edit
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  got  (de-input:reg (gj:reg jon 'input') &)
  ?:  ?=(%| -.got)  (refuse 'edit' p.got)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'edit' 'no such registration')
  ?.  (active:reg u.cur)  (refuse 'edit' 'not active')
  =/  r=reg:reg  (note-hist:reg (with-input:reg u.cur p.got) by 'edited' now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'edit' & '' by rid)
  (pure:m &)
::  +do-cancel: frees the spots at once
::
++  do-cancel
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'cancel' 'no such registration')
  ?.  (transition-ok:reg status.u.cur %cancelled)  (refuse 'cancel' 'cannot cancel')
  =/  what=@t  (cat 3 'cancelled: ' (end [3 max-notes:reg] (gs:reg jon 'note')))
  =/  was=@tas  status.u.cur
  =/  r=reg:reg  (set-status:reg u.cur(position 0, prior was) %cancelled by what now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'cancel' & '' by rid)
  (pure:m &)
::  +do-advance: one step of the flow, with what the step recorded: the
::  waiver's envelope, the payment's session. The route computed the
::  step; the machine refuses one that does not follow. A `position`
::  key, when present, is written as given: on a lapsed hold going to
::  the wait list the route had just read the tree, so the writer takes
::  its word rather than folding the caps a second time.
::
++  do-advance
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  to=@tas  `@tas`(gs:reg jon 'to')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'advance' 'no such registration')
  ?.  (transition-ok:reg status.u.cur to)
    (refuse 'advance' (rap 3 'cannot go from ' status.u.cur ' to ' to ~))
  =/  pj=json  (gj:reg jon 'payment')
  =/  wj=json  (gj:reg jon 'waiver')
  =/  r=reg:reg  u.cur
  =/  r=reg:reg
    ?~  pj  r
    %_  r
      payment  :*  `@tas`(gs:reg pj 'method')
                   (fall (gn:reg pj 'amount') 0)
                   (fall (gn:reg pj 'gift') 0)
                   `now
                   (gs:reg pj 'ref')
                   |
                   ''
               ==
    ==
  =/  r=reg:reg
    ?~  wj  r
    r(waiver [`@tas`(gs:reg wj 'method') (gs:reg wj 'envelope') `@tas`(gs:reg wj 'status') `now])
  =/  posn=(unit @ud)  (gn:reg jon 'position')
  =/  r=reg:reg  ?~(posn r r(position u.posn))
  =/  r=reg:reg  (set-status:reg r to by (end [3 max-notes:reg] (gs:reg jon 'what')) now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'advance' & to by rid)
  (pure:m &)
::  +do-ask-assist: a pilgrim at the payment step asks for help instead
::  of paying. The mark goes on the registration as well as the status,
::  so the record says they asked however the organizers answer.
::
++  do-ask-assist
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'ask-assist' 'no such registration')
  ?.  =(%payment status.u.cur)  (refuse 'ask-assist' 'not at the payment step')
  =/  r=reg:reg
    %-  set-status:reg
    [u.cur(assistance &) %assistance by 'asked for financial assistance' now]
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'ask-assist' & '' by rid)
  (pure:m &)
::  +do-promote: off the wait list and into the flow. The cap is not
::  checked: the organizer looked.
::
++  do-promote
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'promote' 'no such registration')
  ?.  =(%waitlist status.u.cur)  (refuse 'promote' 'not on the wait list')
  =/  r=reg:reg  (set-status:reg u.cur(position 0) %waiver by promote-what:reg now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'promote' & '' by rid)
  (pure:m &)
::  +do-assist: the organizers' decision on a request for assistance
::
++  do-assist
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ::  not named `by`: that would shadow the map door used below
  =/  who=@t  (by-of jon)
  =/  approve=?  (gb:reg jon 'approve')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'assist' 'no such registration')
  ?.  =(%assistance status.u.cur)  (refuse 'assist' 'not awaiting assistance')
  ;<  s=settings:reg  bind:m  (read-settings 0)
  ::  Approving honours the fee an organizer set for this party: that IS
  ::  the help. A fee set by hand means they pay it, so they go to the
  ::  payment step owing it; no fee set means the whole thing is waived,
  ::  which is what approving has always done and what full assistance
  ::  still is. The organizers' own approval email says "you may complete
  ::  your payment", so this is the reading they were already working to.
  ::
  ::  Keyed on whether a fee was SET, not on whether it is above zero: a
  ::  party given full assistance has no figure set and a computed fee
  ::  above zero, and must not be asked for it.
  =/  set=?  (~(has by owed.s) id.u.cur)
  =/  due=@ud  (fees-total:reg s u.cur)
  =/  r=reg:reg
    ?.  approve
      (set-status:reg u.cur %payment who 'assistance declined' now)
    ?:  &(set (gth due 0))
      (set-status:reg u.cur %payment who 'assistance approved: the fee set by hand is due' now)
    %-  set-status:reg
    :*  u.cur(payment [%assistance 0 0 `now '' | ''])
        %complete  who  'assistance approved: the fee is waived'  now
    ==
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'assist' & ?:(approve ?:(&(set (gth due 0)) 'approved, fee lowered' 'approved, fee waived') 'declined') who rid)
  (pure:m &)
::  +do-fee-due: a waived fee that is due after all. Approving
::  assistance writes the fee off and completes the registration, so a
::  party granted a REDUCED fee by hand and then approved ends up owing
::  nothing - which is not what anybody meant. This puts them back at
::  the payment step for whatever their fee now says, and the fee set by
::  hand is untouched, so it is the reduced figure they are asked for.
::
::  Only from %complete and only when the fee was waived: a card payment
::  is never unpicked this way.
::
++  do-fee-due
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  who=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'fee-due' 'no such registration')
  ?.  =(%complete status.u.cur)  (refuse 'fee-due' 'not a complete registration')
  ?.  =(%assistance method.payment.u.cur)
    (refuse 'fee-due' 'the fee was not waived, so there is nothing to undo')
  =/  r=reg:reg
    %-  set-status:reg
    :*  u.cur(payment [%none 0 0 ~ '' | ''])
        %payment  who  'the waived fee is due after all'  now
    ==
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'fee-due' & 'the waived fee is due after all' who rid)
  (pure:m &)
::  +do-note: a request fiber's outcome, in the ring. A stub email lands
::  here so a rehearsal can read what would have been sent.
::
++  do-note
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ~  bind:m
    %-  note-rid
    :*  (end [3 32] (gs:reg jon 'what'))
        (gb:reg jon 'ok')
        (end [3 500] (gs:reg jon 'why'))
        (by-of jon)
        (rid-of jon)
    ==
  (pure:m |)
::  +do-intent-add: a pilgrim in spirit. The route checked all of this;
::  the writer checks it again against the tree as it is now, so a
::  setting flipped back under the request still turns it away.
::
++  do-intent-add
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  id=@t  (gs:reg jon 'id')
  ?.  (ok-rid:reg id)  (refuse 'intent-add' 'id: bad')
  =/  got  (de-spirit:reg jon)
  ?:  ?=(%| -.got)  (refuse 'intent-add' p.got)
  ;<  sj=json  bind:m  (read-json (rf 0 / %'settings.json'))
  ?.  =(%spirit (signup-mode:reg sj))  (refuse 'intent-add' 'closed')
  ;<  have=(list intent:reg)  bind:m  (load-intents 0)
  ?:  (gte (lent have) max-intents:reg)  (refuse 'intent-add' 'full')
  ?:  (lien have |=(i=intent:reg =(id id.i)))  (refuse 'intent-add' 'id: taken')
  ;<  now=@da  bind:m  get-time:io
  =/  i=intent:reg  [`@ta`id now now email.p.got text.p.got ~ %none '']
  ;<  ~  bind:m  (write-intent 0 i &)
  ;<  ~  bind:m  (note-rid 'intent-add' & id 'pilgrim' '')
  (pure:m &)
::  +do-intent-set: an organizer's tags, flag or note on one. A key the
::  poke leaves out keeps what is stored.
::
++  do-intent-set
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  id=@t  (gs:reg jon 'id')
  =/  by=@t  (by-of jon)
  ?.  (ok-rid:reg id)  (refuse 'intent-set' 'id: bad')
  ?.  (is-admin by)  (refuse 'intent-set' 'organizers only')
  ;<  cur=(unit intent:reg)  bind:m  (find-intent 0 `@ta`id)
  ?~  cur  (refuse 'intent-set' 'no such intention')
  =/  got  (intent-change u.cur jon)
  ?:  ?=(%| -.got)  (refuse 'intent-set' p.got)
  ?:  =(p.got u.cur)  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (write-intent 0 p.got(updated now) |)
  ;<  ~  bind:m  (note-rid 'intent-set' & id by '')
  (pure:m &)
::  +intent-change: an intention with an organizer's change laid on it,
::  or what was wrong with the change. The route and the writer both ask.
::
++  intent-change
  |=  [cur=intent:reg jon=json]
  ^-  (each intent:reg @t)
  =/  tg=(each (list @t) @t)
    ?.  (has-key:reg jon 'tags')  [%& tags.cur]
    ?.  ?=([%a *] (gj:reg jon 'tags'))  [%| 'tags: a list is required']
    (clean-tags:reg (strings:reg (ga:reg jon 'tags')))
  ?:  ?=(%| -.tg)  [%| p.tg]
  =/  f=@t  ?.((has-key:reg jon 'flag') flag.cur (gs:reg jon 'flag'))
  ?.  (ok-flag:reg f)  [%| 'flag: none, hidden or spam']
  =/  n=@t  ?.((has-key:reg jon 'notes') notes.cur (gs:reg jon 'notes'))
  ?:  (over-cap:reg n max-notes:reg)  [%| 'notes: too long']
  [%& cur(tags p.tg, flag `@tas`f, notes n)]
::  +do-set-doc: one of the three documents, whole
::
++  do-set-doc
  |=  [name=@ta op=@t jon=json]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  sent=json  (gj:reg jon 'doc')
  ?.  ?=([%o *] sent)  (refuse op 'doc: an object is required')
  ;<  cur=json  bind:m  (read-json (rf 0 / name))
  ::  The copy document is MERGED, never replaced. A release may retire a
  ::  key, and +with-starter then stops showing it; anything that read
  ::  the document and wrote it back whole would take the organizer's own
  ::  words away with it, silently and for good. Nothing in the app
  ::  writes copy.json whole today — the pages write one key at a time —
  ::  and this is what keeps that true if something ever does. The other
  ::  documents are replaced as before, because a count has to be
  ::  removable.
  ::  The counts document is merged too, field by field: a phone sends
  ::  only the counts it has, and the backoffice only the fields an
  ::  organizer changed, so two people saving the evening's numbers
  ::  never write over each other. A count is removed by sending it as
  ::  null, which is what an emptied box sends.
  ?:  =(%'counts.json' name)
    ::  read strictly: read-json answers an empty object for a file it
    ::  could not read, and merging onto that would write the sent
    ::  fields as the whole document, every other count gone
    ;<  vw=view:nexus  bind:m  (peek:io (rf 0 / name) ~)
    =/  have=(unit json)
      ?.  ?=([%file *] vw)  `[%o ~]
      (mole |.(!<(json (need-vase:tarball sang.vw))))
    ?~  have  (refuse op 'counts.json could not be read')
    =/  base=json  ?:(?=([%o *] u.have) u.have [%o ~])
    =/  doc=json  (merge-json:reg base sent)
    ?:  =(base doc)
      ;<  ~  bind:m  (note-rid op & 'unchanged' (by-of jon) '')
      (pure:m |)
    ;<  ~  bind:m  (over:io (rf 0 / name) [[/ %json] doc])
    ;<  ~  bind:m  (note-rid op & '' (by-of jon) '')
    (pure:m &)
  =/  doc=json
    ?.  ?&(=(%'copy.json' name) ?=([%o *] cur))  sent
    ::  and only strings the app actually has. A caller that sends the
    ::  wrong shape then adds nothing; between the two rules this route
    ::  can no longer damage the copy document at all, whatever it is
    ::  handed. Proved by handing it a doubly wrapped document, which
    ::  before the merge would have replaced every string with one key.
    =/  keep=(map @t json)
      %-  ~(gas by *(map @t json))
      %+  skim  ~(tap by p.sent)
      |=([k=@t *] (has-key:reg starter-copy:reg k))
    [%o (~(uni by p.cur) keep)]
  ?:  =(cur doc)
    ;<  ~  bind:m  (note-rid op & 'unchanged' (by-of jon) '')
    (pure:m |)
  ;<  ~  bind:m  (over:io (rf 0 / name) [[/ %json] doc])
  ;<  ~  bind:m  (note-rid op & '' (by-of jon) '')
  (pure:m &)
::  +do-set-copy-key: one copy string, named by its key. The route read
::  the document and refused an unknown key; the writer reads it again,
::  because the document may have moved under the answer. The ring
::  entry carries the key as its why, so the log names what changed.
::
++  do-set-owed
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ::  not named `by`: that would shadow the map door used below
  =/  who=@t  (by-of jon)
  ?:  =(%$ rid)  (refuse 'set-owed' 'rid: required')
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'set-owed' 'no such registration')
  ::  clear puts the computed fee back; otherwise an amount in cents,
  ::  which may be 0 for a party the organizers are not charging
  =/  clear=?  (gb:reg jon 'clear')
  =/  amt=(unit @ud)  (gn:reg jon 'amount')
  ?:  &(!clear ?=(~ amt))  (refuse 'set-owed' 'amount: a whole number of cents is required')
  ?:  &(!clear (gth (need amt) 1.000.000))  (refuse 'set-owed' 'amount: over $10,000')
  ;<  raw=json  bind:m  (read-json (rf 0 / %'settings.json'))
  ?.  ?=([%o *] raw)  (refuse 'set-owed' 'settings: an object is required')
  =/  was=json  (gj:reg raw 'fee_overrides')
  =/  m0=(map @t json)  ?:(?=([%o *] was) p.was ~)
  =/  m1=(map @t json)
    ?:  clear  (~(del by m0) `@t`rid)
    (~(put by m0) `@t`rid (en-num:reg (need amt)))
  =/  doc=json  [%o (~(put by p.raw) 'fee_overrides' [%o m1])]
  ;<  ~  bind:m  (over:io (rf 0 / %'settings.json') [[/ %json] doc])
  ;<  now=@da  bind:m  get-time:io
  =/  what=@t
    ?:  clear  'fee put back to the computed one'
    (rap 3 ~['fee set by hand to $' (dollars:reg (need amt))])
  =/  r=reg:reg  (note-hist:reg u.cur who what now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'set-owed' & what who rid)
  (pure:m &)
++  do-set-copy-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  key=@t  (gs:reg jon 'key')
  =/  vj=json  (gj:reg jon 'value')
  ?:  =('' key)  (refuse 'set-copy-key' 'key: required')
  ::  a poke with no value, or a value that is a number or a boolean,
  ::  would store the empty string over a string somebody reads
  ?.  ?=([%s *] vj)  (refuse 'set-copy-key' 'value: a string is required')
  =/  val=@t  p.vj
  ?:  (over-cap:reg val (copy-cap:reg key))  (refuse 'set-copy-key' 'value: too long')
  ;<  raw-cur=json  bind:m  (read-json (rf 0 / %'copy.json'))
  ?.  ?=([%o *] raw-cur)  (refuse 'set-copy-key' 'copy: an object is required')
  ::  the strings a release added are filled in here, so the first edit
  ::  brings this ship's own document up to the release it is running
  =/  cur=json  (with-starter:reg raw-cur)
  ?.  ?=([%o *] cur)  (refuse 'set-copy-key' 'copy: an object is required')
  ?.  (~(has by p.cur) key)  (refuse 'set-copy-key' 'key: not in copy')
  ?:  &(=(`json`s+val (fall (~(get by p.cur) key) ~)) =(cur raw-cur))
    ;<  ~  bind:m  (note-rid 'set-copy-key' & key (by-of jon) '')
    (pure:m |)
  =/  doc=json  [%o (~(put by p.cur) key s+val)]
  ;<  ~  bind:m  (over:io (rf 0 / %'copy.json') [[/ %json] doc])
  ;<  ~  bind:m  (note-rid 'set-copy-key' & key (by-of jon) '')
  (pure:m &)
::  ==  reads and writes on the tree
::
++  read-json
  |=  road=road:tarball
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io road ~)
  ?.  ?=([%file *] vw)  (pure:m [%o ~])
  (pure:m (fall (mole |.(!<(json (need-vase:tarball sang.vw)))) [%o ~]))
++  read-settings
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,settings:reg)
  ^-  form:m
  ;<  sj=json  bind:m  (read-json (rf up / %'settings.json'))
  (pure:m (de-settings:reg sj))
::  +load-regs: every registration under /regs
::
++  load-regs
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list reg:reg))
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv up /regs) ~)
  ?.  ?=([%ball *] vw)  (pure:m ~)
  ?~  fil.ball.vw  (pure:m ~)
  %-  pure:m
  %+  murn  ~(tap by contents.u.fil.ball.vw)
  |=  [nam=@ta c=[=sang:tarball gain=? bang=(unit tang)]]
  (read-reg:reg (sang-noun:tarball sang.c))
++  find-reg
  |=  [up=@ud rid=@ta]
  =/  m  (fiber:fiber:nexus ,(unit reg:reg))
  ^-  form:m
  ?:  =('' rid)  (pure:m ~)
  ;<  vw=view:nexus  bind:m  (peek:io (rf up /regs rid) ~)
  ?.  ?=([%file *] vw)  (pure:m ~)
  (pure:m (read-reg:reg (sang-noun:tarball sang.vw)))
::  +write-reg: a fresh registration with retention on, or the new
::  version of one that exists
::
++  write-reg
  |=  [up=@ud r=reg:reg fresh=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  road=road:tarball  (rf up /regs id.r)
  ?.  fresh
    (over:io road [[/register %reg] `stored-reg:reg`[%3 r]])
  ;<  *  bind:m  (make-gained-soft:io road |+[[[/register %reg] `stored-reg:reg`[%3 r]] ~])
  (pure:m ~)
::  +load-intents: every pilgrim in spirit under /intents
::
++  load-intents
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list intent:reg))
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv up /intents) ~)
  ?.  ?=([%ball *] vw)  (pure:m ~)
  ?~  fil.ball.vw  (pure:m ~)
  %-  pure:m
  %+  murn  ~(tap by contents.u.fil.ball.vw)
  |=  [nam=@ta c=[=sang:tarball gain=? bang=(unit tang)]]
  (read-intent:reg (sang-noun:tarball sang.c))
++  find-intent
  |=  [up=@ud id=@ta]
  =/  m  (fiber:fiber:nexus ,(unit intent:reg))
  ^-  form:m
  ?:  =('' id)  (pure:m ~)
  ;<  vw=view:nexus  bind:m  (peek:io (rf up /intents id) ~)
  ?.  ?=([%file *] vw)  (pure:m ~)
  (pure:m (read-intent:reg (sang-noun:tarball sang.vw)))
::  +write-intent: a fresh one with retention on, or the new version of
::  one that exists
::
++  write-intent
  |=  [up=@ud i=intent:reg fresh=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  road=road:tarball  (rf up /intents id.i)
  ?.  fresh
    (over:io road [[/register %intent] `stored-intent:reg`[%1 i]])
  ;<  *  bind:m  (make-gained-soft:io road |+[[[/register %intent] `stored-intent:reg`[%1 i]] ~])
  (pure:m ~)
::  +poke-writer: one op to /main.sig from a request fiber
::
::  +mail-link: the one link a template carries. A manage link is a
::  password, so it is built here and never written to the ring.
::
++  mail-link
  |=  [site=@t tpl=@t r=reg:reg]
  ^-  @t
  ?:  =('sign' tpl)  (sign-link site r)
  =/  route=@t
    ?:  =('checkin' tpl)  'checkin'
    ?:  ?|(=('promoted' tpl) =('assistance_declined' tpl) =('reminder' tpl))  'next'
    'manage'
  (rap 3 ~[site '/apps/register/#' route '/' id.r '/' token.r])
::  +mail-vars: what every template may name. A template that does not
::  use one simply never mentions it.
::
++  mail-vars
  |=  [r=reg:reg posn=@ud day=@t]
  ^-  (list [@t @t])
  :~  ['first' ?~(people.r '' first.i.people.r)]
      ['position' (crip (a-co:co posn))]
      ['day' day]
      ['email' email.contact.r]
  ==
::  +try-send: the Resend call itself, or nothing when the app is in
::  stub mode. Its own arm so both answers have the one type: a fork
::  between two differently-typed fibers will not compile.
::
++  try-send
  |=  [live=? key=@t from=@t to=@t subject=@t text=@t]
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  live  (pure:m [& ''])
  ;<  res=[status=@ud body=@t]  bind:m
    %^  fetch  %mail  ~m2
    :^  %'POST'  api:resend  (headers:resend key)
    `(as-octs:mimes:html (send-body:resend from to subject text))
  =/  sent=(unit @t)  (read-send:resend status.res body.res)
  (pure:m ?^(sent [& ''] [| (why-not:resend status.res body.res)]))
::  +send-mail: one template to one registration.
::
::  In stub mode, with no Resend key, or with no address, it writes the
::  ring note it has always written and sends nothing, so the gate and
::  the rehearsals are unchanged. When it does send, the ring still
::  holds only the template, the recipient's registration and the
::  subject: never the body, because the body carries the link.
::
++  send-mail
  |=  [r=reg:reg tpl=@t mark=@t vars=(list [@t @t]) by=@t]
  ::  answers the subject as well as the outcome, so a caller that shows
  ::  an organizer what went out shows what really went out rather than
  ::  filling the template a second time from a shorter list
  =/  m  (fiber:fiber:nexus ,[ok=? subj=@t])
  ^-  form:m
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  =/  cj=json  (with-starter:reg raw-cj)
  =/  s=settings:reg  (de-settings:reg sj)
  =/  mj=json  (gj:reg sj 'mail')
  =/  key=@t  (gs:reg mj 'resend_key')
  =/  from=@t  (gs:reg mj 'from')
  =/  to=@t  email.contact.r
  =/  site=@t  (site-url sj)
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.r)
  =/  missing=@t  (missing-names r sigs)
  ::  everything a template may name. The legend on the Emails page is
  ::  this list; if a variable is added here it belongs there too.
  =/  all=(list [@t @t])
    %+  weld  vars
    ^-  (list [@t @t])
    :~  ['site' site]
        ['link' (mail-link site tpl r)]
        ['total' (cat 3 '$' (dollars:reg (fees-total:reg s r)))]
        ['track' (gs:reg cj ?:(=(%bambino track.r) 'track.bambino' 'track.full'))]
        ['people' (crip (a-co:co (lent people.r)))]
        ['event' (gs:reg (gj:reg sj 'event') 'name')]
        ['sign_link' (sign-link site r)]
        ['missing' missing]
    ==
  =/  raws=@t  (gs:reg cj (rap 3 ~['email.' tpl '.subject']))
  ::  the morning's link carries the signing link too, for a party with
  ::  someone still to sign. Its own key, so an organizer's edited body
  ::  still gets it.
  =/  rawb=@t
    =/  b=@t  (gs:reg cj (rap 3 ~['email.' tpl '.body']))
    ?.  &(=('checkin' tpl) !=('' missing))  b
    (rap 3 ~[b '\0a\0a' (gs:reg cj 'email.checkin.sign_line')])
  =/  subj=@t
    ?:  =('' raws)  (rap 3 ~['no copy for email.' tpl '.subject'])
    (fill:reg raws all)
  =/  live=?  ?&(=(%live mode.s) !=('' key) !=('' from) !=('' to))
  ;<  got=[ok=? why=@t]  bind:m
    (try-send live key from to subj (fill:reg rawb all))
  =/  ok=?  ok.got
  =/  note=json
    %-  pairs:enjs:format
    :~  ['op' s+'note']  ['what' s+mark]  ['ok' b+ok]
        ['why' s+?:(ok subj (rap 3 ~['not sent (' why.got '): ' subj]))]
        ['by' s+?:(live 'mail' 'stub')]  ['rid' s+id.r]
    ==
  ;<  *  bind:m  (poke-writer note)
  (pure:m [ok subj])
++  poke-writer
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,(unit tang))
  ^-  form:m
  (poke-soft:io (rf 1 / %'main.sig') [[/ %json] jon])
::  +lower: ascii lowercase
::
++  lower  |=(t=@t ^-(@t (crip (cass (trip t)))))
::  +is-admin: an actor the owner's routes named, 'admin:<name>'
::
++  is-admin  |=(by=@t ^-(? =('admin:' (end [3 6] by))))
::  +dup-of: an active registration under this email, other than rid.
::
::  One email, one registration. This refuses a second sign-up under an
::  address already registered, and it is the rule somebody asks to have
::  relaxed roughly once a season: a man signing his wife and daughter up
::  separately meets it and is turned away, which reads like a bug.
::
::  It is not. +serve-resend below asks this same arm which registration
::  an address owns, and hands back the link to it. That link is the
::  password to the registration. Two active registrations under one
::  address and this arm would have to CHOOSE, and the choice would be
::  whichever came first in the tree: somebody asking for their own lost
::  link could be sent a stranger's, and anybody who knew an address
::  could attach themselves to the registration behind it.
::
::  So the rule guards the token, not the reports, and it stays.
::  sneagan, 2026-09-30: "we can't have people accidentally or
::  maliciously merging their account with others." The way to sign up a
::  second party under one address is to add them to the registration
::  that address already owns, which since today can be paid for.
::
++  dup-of
  |=  [regs=(list reg:reg) email=@t rid=@ta]
  ^-  (unit reg:reg)
  =/  want=@t  (lower email)
  ?:  =('' want)  ~
  |-  ^-  (unit reg:reg)
  ?~  regs  ~
  ?:  ?&  (active:reg i.regs)
          !=(rid id.i.regs)
          =(want (lower email.contact.i.regs))
      ==
    `i.regs
  $(regs t.regs)
::  +without: every registration but one
::
++  without
  |=  [regs=(list reg:reg) rid=@ta]
  ^-  (list reg:reg)
  (skip regs |=(r=reg:reg =(rid id.r)))
::  ==  HTTP
::
++  send-json
  |=  [eyre-id=@ta code=@ud jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  bod=octs  (as-octs:mimes:html (en:json:html jon))
  =/  heads
    :~  ['content-type' 'application/json']
        ['cache-control' 'no-store']
    ==
  (send-simple:srv eyre-id [[code heads] `bod])
++  send-err
  |=  [eyre-id=@ta code=@ud msg=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (send-json eyre-id code (pairs:enjs:format ~[['error' s+msg]]))
++  send-ok
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
::  +serve-file: one of the page files, with its own type and nosniff
::
++  serve-file
  |=  [eyre-id=@ta name=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  ct=(unit @t)
    ?+  name  ~
      %'public.html'  `'text/html; charset=utf-8'
      %'public.css'   `'text/css; charset=utf-8'
      %'public.js'    `'text/javascript; charset=utf-8'
      %'admin.html'   `'text/html; charset=utf-8'
      %'admin.css'    `'text/css; charset=utf-8'
      %'admin.js'     `'text/javascript; charset=utf-8'
      %'checkin.html'  `'text/html; charset=utf-8'
      %'checkin.css'   `'text/css; charset=utf-8'
      %'checkin.js'    `'text/javascript; charset=utf-8'
    ==
  ?~  ct  (send-err eyre-id 404 'no such file')
  ;<  vw=view:nexus  bind:m  (peek:io (rf 1 / name) `[/ %mime])
  ?.  ?=([%file *] vw)  (send-err eyre-id 404 'no such file')
  =/  got=(unit mime)  (mole |.(!<(mime (need-vase:tarball sang.vw))))
  ?~  got  (send-err eyre-id 500 'unreadable file')
  =/  heads
    :~  ['content-type' u.ct]
        ['cache-control' 'no-cache']
        ['x-content-type-options' 'nosniff']
    ==
  (send-simple:srv eyre-id [[200 heads] `q.u.got])
::  +serve-asset: a PWA asset, with its own type, its own cache rule and
::  whatever extra header it needs. No nosniff: a service worker and a
::  manifest are fetched by the browser itself, which reads the type.
::
++  serve-asset
  |=  [eyre-id=@ta name=@ta ct=@t cc=@t extra=(list [@t @t])]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rf 1 / name) `[/ %mime])
  ?.  ?=([%file *] vw)  (send-err eyre-id 404 'no such file')
  =/  got=(unit mime)  (mole |.(!<(mime (need-vase:tarball sang.vw))))
  ?~  got  (send-err eyre-id 500 'unreadable file')
  =/  base=(list [@t @t])  ~[['content-type' ct] ['cache-control' cc]]
  (send-simple:srv eyre-id [[200 (weld base extra)] `q.u.got])
::  +handle-request: one HTTP request, on its own ephemeral fiber. The
::  public routes need no cookie and prove themselves with the
::  registration's token. Everything under /api/admin needs the owner:
::  eyre's authenticated flag with src equal to our.
::
++  handle-request
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  [src=@p req=inbound-request:eyre]  bind:m
    (get-state-as:io ,[src=@p inbound-request:eyre])
  ;<  our=@p  bind:m  get-our:io
  =/  parsed  (parse-url:http-utils url.request.req)
  ::  drop /apps/register; a trailing slash parses as a trailing empty knot
  =/  suffix0=path  (slag 2 site.parsed)
  =/  suffix=path
    ?:  &(?=(^ suffix0) =('' (rear `path`suffix0)))  (snip `path`suffix0)
    suffix0
  =/  meth=@t  method.request.req
  =/  owner=?  &(authenticated.req =(src our))
  =/  own  |=(f=form:m ^-(form:m ?:(owner f (send-err eyre-id 403 'owner only'))))
  ::  the organizer's name, from the header the backoffice sends. A
  ::  change without one is refused so the page can ask.
  =/  actor=@t
    (end [3 max-by:reg] (fall (get-header:http 'x-actor' header-list.request.req) ''))
  =/  admin-by=@t  (cat 3 'admin:' actor)
  =/  act  |=(f=form:m ^-(form:m ?:(=('' actor) (send-err eyre-id 400 'actor: required') f)))
  ::  a body is read as JSON, so a request carrying one says it is JSON
  =/  ctype=@t
    =/  raw=tape
      (cass (trip (fall (get-header:http 'content-type' header-list.request.req) '')))
    (crip raw)
  ?:  ?&  |(=('POST' meth) =('PUT' meth))
          ?=(^ body.request.req)
          !=(0 p.u.body.request.req)
          !=('application/json' (end [3 16] ctype))
      ==
    (send-err eyre-id 415 'content-type: application/json required')
  =/  jon=json
    (fall (de:json:html ?~(body.request.req '' q.u.body.request.req)) ~)
  =/  args=quay:eyre  args.parsed
  =/  tok=@t  (fall (get-key:kv:html-utils 't' args) '')
  =/  s2=@ta  ?:(?=([@ @ @ *] suffix) i.t.t.suffix %$)
  =/  s3=@ta  ?:(?=([@ @ @ @ *] suffix) i.t.t.t.suffix %$)
  ?:  &(=('GET' meth) ?=(~ suffix))                              (serve-file eyre-id %'public.html')
  ?:  &(=('GET' meth) ?=([%'public.css' ~] suffix))               (serve-file eyre-id %'public.css')
  ?:  &(=('GET' meth) ?=([%'public.js' ~] suffix))                (serve-file eyre-id %'public.js')
  ?:  &(=('GET' meth) ?=([%api %status ~] suffix))               (serve-status eyre-id owner)
  ?:  &(=('POST' meth) ?=([%api %draft ~] suffix))               (serve-draft eyre-id jon)
  ?:  &(=('POST' meth) ?=([%api %submit ~] suffix))              (serve-submit eyre-id jon)
  ?:  &(=('GET' meth) ?=([%api %reg @ ~] suffix))                (serve-reg eyre-id s2 tok)
  ?:  &(=('GET' meth) ?=([%api %reg @ %checkin ~] suffix))       (serve-checkin-page eyre-id s2 tok)
  ?:  &(=('POST' meth) ?=([%api %reg @ %checkin ~] suffix))      (serve-self-checkin eyre-id s2 tok jon)
  ?:  &(=('POST' meth) ?=([%api %reg @ %edit ~] suffix))         (serve-edit eyre-id s2 tok jon 'pilgrim')
  ?:  &(=('POST' meth) ?=([%api %reg @ %cancel ~] suffix))       (serve-cancel eyre-id s2 tok jon 'pilgrim')
  ?:  &(=('POST' meth) ?=([%api %reg @ %sign ~] suffix))         (serve-sign eyre-id s2 tok jon)
  ?:  &(=('GET' meth) ?=([%api %reg @ %waivers ~] suffix))       (serve-waivers eyre-id s2 tok)
  ?:  &(=('POST' meth) ?=([%api %reg @ %'sign-person' ~] suffix))
    ::  who signed from where: the proxy's address when there is one
    =/  xff=(unit @t)  (get-header:http 'x-forwarded-for' header-list.request.req)
    =/  ip=@t
      ?^  xff  (end [3 200] u.xff)
      ::  scot renders .127.0.0.1; the record keeps the plain address
      %+  rsh  [3 1]
      ?-  -.address.req
        %ipv4  (scot %if +.address.req)
        %ipv6  (scot %is +.address.req)
      ==
    =/  ua=@t  (end [3 400] (fall (get-header:http 'user-agent' header-list.request.req) ''))
    (serve-sign-person eyre-id s2 tok jon ip ua)
  ::  the waiver the pilgrims sign, and its two pages as images
  ?:  &(=('GET' meth) ?=([%'waiver.pdf' ~] suffix))
    (serve-asset eyre-id %'waiver.pdf' 'application/pdf' 'public, max-age=3600' ~)
  ?:  &(=('GET' meth) ?=([%'waiver-1.png' ~] suffix))
    (serve-asset eyre-id %'waiver-1.png' 'image/png' 'public, max-age=3600' ~)
  ?:  &(=('GET' meth) ?=([%'waiver-2.png' ~] suffix))
    (serve-asset eyre-id %'waiver-2.png' 'image/png' 'public, max-age=3600' ~)
  ?:  &(=('POST' meth) ?=([%api %reg @ %pay ~] suffix))          (serve-pay eyre-id s2 tok jon)
  ?:  &(=('POST' meth) ?=([%api %reg @ %assist ~] suffix))        (serve-ask-assist eyre-id s2 tok)
  ::  where Stripe sends the pilgrim back, and where it tells the ship
  ::  the same thing a second time. Neither is trusted: both take only
  ::  a session id and ask Stripe itself what happened.
  ?:  &(=('GET' meth) ?=([%pay %return ~] suffix))
    %:  serve-pay-return
      eyre-id
      (fall (get-key:kv:html-utils 'rid' args) '')
      tok
      (fall (get-key:kv:html-utils 'sid' args) '')
    ==
  ?:  &(=('POST' meth) ?=([%hooks %stripe ~] suffix))            (serve-stripe-hook eyre-id ?~(body.request.req '' q.u.body.request.req))
  ?:  &(=('POST' meth) ?=([%api %resend-link ~] suffix))         (serve-resend eyre-id jon)
  ?:  &(=('POST' meth) ?=([%api %spirit ~] suffix))              (serve-spirit eyre-id jon)
  ::  the PWA assets, served WITHOUT the cookie on purpose. A browser
  ::  fetches a manifest, an icon and a service worker uncredentialed:
  ::  only Chrome honours crossorigin=use-credentials and iOS never
  ::  sends a cookie for an icon. Behind the owner gate they answer 403
  ::  and the install degrades silently to a bookmark with no standalone
  ::  window. Nothing here is private: a name, two colours, a check mark
  ::  and a caching worker. Lattice serves its own the same way.
  ?:  &(=('GET' meth) ?=([%'manifest.json' ~] suffix))
    (serve-asset eyre-id %'manifest.json' 'application/manifest+json' 'public, max-age=86400' ~)
  ?:  &(=('GET' meth) ?=([%'sw.js' ~] suffix))
    ::  service-worker-allowed widens the scope past the worker's own
    ::  directory, and no-cache so a new worker reaches the phone
    %^  serve-asset  eyre-id  %'sw.js'
    ['text/javascript; charset=utf-8' 'no-cache' ~[['service-worker-allowed' '/apps/register/']]]
  ::  the event's own logo, served to anyone: the pilgrim's page wears it
  ?:  &(=('GET' meth) ?=([%'logo.png' ~] suffix))
    (serve-asset eyre-id %'logo.png' 'image/png' 'public, max-age=86400' ~)
  ::  the event's own favicon, the Order of Malta cross, served without a
  ::  cookie: a browser fetches a favicon uncredentialed, and it is the
  ::  same mark the public site wears
  ?:  &(=('GET' meth) ?=([%'favicon.png' ~] suffix))
    (serve-asset eyre-id %'favicon.png' 'image/png' 'public, max-age=86400' ~)
  ?:  &(=('GET' meth) ?=([%'icon-192.png' ~] suffix))
    (serve-asset eyre-id %'icon-192.png' 'image/png' 'public, max-age=86400' ~)
  ?:  &(=('GET' meth) ?=([%'icon-512.png' ~] suffix))
    (serve-asset eyre-id %'icon-512.png' 'image/png' 'public, max-age=86400' ~)
  ::  the volunteers' check-in app. The page, its script and its style
  ::  are the owner's, like the backoffice; a volunteer opens it with
  ::  the ship's own login, and the page redirects there without one.
  ?:  &(=('GET' meth) ?=([%checkin ~] suffix))
    ?.(owner (send-login eyre-id '/apps/register/checkin') (serve-file eyre-id %'checkin.html'))
  ?:  &(=('GET' meth) ?=([%'checkin.css' ~] suffix))             (own (serve-file eyre-id %'checkin.css'))
  ?:  &(=('GET' meth) ?=([%'checkin.js' ~] suffix))              (own (serve-file eyre-id %'checkin.js'))
  ?:  &(=('GET' meth) ?=([%api %checkin %roster ~] suffix))
    (own (serve-checkin-roster eyre-id (fall (get-key:kv:html-utils 'day' args) '')))
  ?:  &(=('POST' meth) ?=([%api %checkin ~] suffix))             (own (act (serve-checkin eyre-id jon admin-by)))
  ::  the backoffice itself. Without the cookie it is a redirect to
  ::  eyre's login form, not a refusal: an organizer opened a link.
  ?:  &(=('GET' meth) ?=([%admin ~] suffix))
    ?.(owner (send-login eyre-id '/apps/register/admin') (serve-file eyre-id %'admin.html'))
  ?:  &(=('GET' meth) ?=([%'admin.css' ~] suffix))               (own (serve-file eyre-id %'admin.css'))
  ?:  &(=('GET' meth) ?=([%'admin.js' ~] suffix))                (own (serve-file eyre-id %'admin.js'))
  ?:  &(=('GET' meth) ?=([%'pdf-lib.min.js' ~] suffix))
    (own (serve-asset eyre-id %'pdf-lib.min.js' 'text/javascript; charset=utf-8' 'no-cache' ~))
  ?:  &(=('POST' meth) ?=([%api %admin %'sign-mail' ~] suffix))  (own (act (serve-sign-mail eyre-id jon admin-by)))
  ?:  &(=('GET' meth) ?=([%api %admin %regs ~] suffix))          (own (serve-regs eyre-id))
  ?:  &(=('GET' meth) ?=([%api %admin %reg @ ~] suffix))         (own (serve-admin-reg eyre-id s3))
  ?:  &(=('POST' meth) ?=([%api %admin %reg @ ~] suffix))        (own (act (serve-admin-act eyre-id s3 jon admin-by)))
  ?:  &(=('GET' meth) ?=([%api %admin %settings ~] suffix))      (own (serve-settings eyre-id))
  ?:  &(=('GET' meth) ?=([%api %admin %'stripe-check' ~] suffix))  (own (serve-stripe-check eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %admin %settings ~] suffix))      (own (act (serve-set-settings eyre-id jon admin-by)))
  ?:  &(=('GET' meth) ?=([%api %admin %copy ~] suffix))          (own (serve-doc eyre-id %'copy.json'))
  ?:  &(=('PUT' meth) ?=([%api %admin %copy ~] suffix))          (own (act (serve-set-doc eyre-id 'set-copy' jon admin-by)))
  ?:  &(=('POST' meth) ?=([%api %admin %copy %set ~] suffix))     (own (act (serve-set-copy-key eyre-id jon admin-by)))
  ?:  &(=('GET' meth) ?=([%api %admin %counts ~] suffix))        (own (serve-doc eyre-id %'counts.json'))
  ?:  &(=('GET' meth) ?=([%api %admin %log ~] suffix))           (own (serve-log eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %admin %counts ~] suffix))        (own (act (serve-set-doc eyre-id 'set-counts' jon admin-by)))
  ?:  &(=('POST' meth) ?=([%api %admin %add ~] suffix))          (own (act (serve-add eyre-id jon admin-by)))
  ?:  &(=('POST' meth) ?=([%api %admin %'checkin-mail' ~] suffix))  (own (act (serve-checkin-mail eyre-id jon admin-by)))
  ?:  &(=('GET' meth) ?=([%api %admin %export @ ~] suffix))      (own (serve-export eyre-id s3))
  ?:  &(=('GET' meth) ?=([%api %admin %intents ~] suffix))       (own (serve-intents eyre-id))
  ?:  &(=('POST' meth) ?=([%api %admin %intent @ ~] suffix))     (own (act (serve-intent-act eyre-id s3 jon admin-by)))
  ?:  &(=('POST' meth) ?=([%api %admin %import ~] suffix))       (own (act (serve-import eyre-id jon args admin-by)))
  (send-err eyre-id 404 'no such route')
::  +with-reg: the registration a public route names, proven by its
::  token. A wrong token and a missing registration answer the same.
::
++  with-reg
  |=  [eyre-id=@ta rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,(unit reg:reg))
  ^-  form:m
  ?.  (ok-rid:reg rid)  (pure:m ~)
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 `@ta`rid)
  ?~  cur  (pure:m ~)
  ?.  &(!=('' tok) =(tok token.u.cur))  (pure:m ~)
  (pure:m cur)
::  +serve-status: the meter, the caps, the window and the copy. It
::  says `owner` so the page knows whether to offer edit mode.
::
++  serve-status
  |=  [eyre-id=@ta owner=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  cj=json  (with-starter:reg raw-cj)
  =/  s=settings:reg  (de-settings:reg sj)
  (send-json eyre-id 200 (status-json:reg s sj cj (tally:reg s regs now) now owner))
::  +serve-draft: a draft the moment there is an email or a phone. The
::  rid and token come back so the page can resume and submit.
::
++  serve-draft
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ?.  (window-open:reg s now)  (send-err eyre-id 403 'closed')
  =/  got  (de-input:reg jon |)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  want=@t  (gs:reg jon 'rid')
  =/  tok=@t  (gs:reg jon 'token')
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id want tok)
  ;<  eny=@uvJ  bind:m  get-entropy:io
  =/  rid=@ta
    ?~  cur  (rid-from:reg eny)
    ?.  =(%draft status.u.cur)  (rid-from:reg eny)
    id.u.cur
  =/  token=@t
    ?~  cur  (token-from:reg eny)
    ?.  =(%draft status.u.cur)  (token-from:reg eny)
    token.u.cur
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'save-draft']  ['rid' s+rid]  ['token' s+token]  ['input' jon]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  (send-json eyre-id 200 (pairs:enjs:format ~[['rid' s+rid] ['token' s+token]]))
::  +serve-submit: validate, check the window, the duplicate and the
::  socials, decide the wait list, and hand the form to the writer,
::  which decides again against the tree as it is when the poke lands.
::
++  serve-submit
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-input:reg jon &)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ?.  (window-open:reg s now)  (send-err eyre-id 403 'closed')
  =/  want=@t  (gs:reg jon 'rid')
  =/  tok=@t  (gs:reg jon 'token')
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id want tok)
  ?:  ?&  ?=(^ cur)
          !=(%draft status.u.cur)
      ==
    (send-err eyre-id 409 'already submitted')
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  eny=@uvJ  bind:m  get-entropy:io
  =/  rid=@ta  ?~(cur (rid-from:reg eny) id.u.cur)
  =/  token=@t  ?~(cur (token-from:reg eny) token.u.cur)
  =/  dup=(unit reg:reg)  (dup-of regs email.contact.p.got rid)
  ?^  dup
    %^  send-json  eyre-id  409
    (pairs:enjs:format ~[['error' s+'email: already registered'] ['code' s+'duplicate']])
  =/  c=counts:reg  (tally:reg s regs now)
  =/  sold=(unit @t)  (socials-ok:reg s c people.p.got ~)
  ?^  sold  (send-err eyre-id 400 u.sold)
  =/  to=@tas  (decide-submit:reg s c track.p.got people.p.got)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'submit']  ['rid' s+rid]  ['token' s+token]  ['input' jon]  ['by' s+'pilgrim']
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  =/  posn=@ud  ?:(=(%waitlist to) +(waitlist.c) 0)
  =/  probe=reg:reg  (new-reg:reg rid token %web p.got now)
  ::  the wait list is the only submit that mails: a held registration
  ::  is still on the page, at its next step
  ::  the mail is built from `probe`, not from a read of the tree: the
  ::  writer applies after this answer leaves, so a read here races it
  ::  and finds nothing, and the wait-listed pilgrim is told nothing
  ;<  *  bind:m
    ?.  =(%waitlist to)  (pure:m ~)
    ;<  *  bind:m  (send-mail probe 'waitlist' 'email.waitlist' (mail-vars probe posn '') 'pilgrim')
    (pure:m ~)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['rid' s+rid]
      ['token' s+token]
      ['status' s+to]
      ['position' (en-num:reg posn)]
      ['fees' (en-num:reg (fees-total:reg s probe))]
  ==
::  +serve-spirit: a pilgrim in spirit, from the landing. Open only in
::  the spirit signup mode. The confirmation goes to an address the
::  first time it sends one, so the form cannot be used to fill
::  somebody's inbox.
::
++  serve-spirit
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  ?.  =(%spirit (signup-mode:reg sj))  (send-err eyre-id 403 'closed')
  ::  a box nobody can see, which only a robot fills in. It is answered
  ::  as a success, so the robot learns nothing from it.
  ?.  =('' (gs:reg jon 'website'))  (send-ok eyre-id)
  =/  got  (de-spirit:reg jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  have=(list intent:reg)  bind:m  (load-intents 1)
  ?:  (gte (lent have) max-intents:reg)  (send-err eyre-id 503 'full')
  ;<  eny=@uvJ  bind:m  get-entropy:io
  =/  id=@ta  (rid-from:reg eny)
  =/  want=@t  (lower email.p.got)
  =/  first=?  !(lien have |=(i=intent:reg =(want (lower email.i))))
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'intent-add']  ['id' s+id]  ['email' s+email.p.got]
        ['text' s+text.p.got]  ['by' s+'pilgrim']
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ;<  *  bind:m
    ?.  first  (pure:m ~)
    ;<  *  bind:m  (send-spirit-mail email.p.got)
    (pure:m ~)
  (send-ok eyre-id)
::  +send-spirit-mail: the one email a pilgrim in spirit gets. Like
::  +send-mail it sends nothing in stub mode or without a key, and the
::  ring holds the subject and never the body.
::
++  send-spirit-mail
  |=  to=@t
  =/  m  (fiber:fiber:nexus ,[ok=? subj=@t])
  ^-  form:m
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  =/  cj=json  (with-starter:reg raw-cj)
  =/  s=settings:reg  (de-settings:reg sj)
  =/  mj=json  (gj:reg sj 'mail')
  =/  key=@t  (gs:reg mj 'resend_key')
  =/  from=@t  (gs:reg mj 'from')
  =/  all=(list [@t @t])
    :~  ['site' (site-url sj)]
        ['event' (gs:reg (gj:reg sj 'event') 'name')]
        ['email' to]
    ==
  =/  subj=@t  (fill:reg (gs:reg cj 'email.spirit.subject') all)
  =/  live=?  ?&(=(%live mode.s) !=('' key) !=('' from) !=('' to))
  ;<  got=[ok=? why=@t]  bind:m
    (try-send live key from to subj (fill:reg (gs:reg cj 'email.spirit.body') all))
  =/  note=json
    %-  pairs:enjs:format
    :~  ['op' s+'note']  ['what' s+'email.spirit']  ['ok' b+ok.got]
        ['why' s+?:(ok.got subj (rap 3 ~['not sent (' why.got '): ' subj]))]
        ['by' s+?:(live 'mail' 'stub')]
    ==
  ;<  *  bind:m  (poke-writer note)
  (pure:m [ok.got subj])
::  +serve-intents: every pilgrim in spirit, newest first
::
++  serve-intents
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  have=(list intent:reg)  bind:m  (load-intents 1)
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['signup' s+(signup-mode:reg sj)]
      ['intents' a+(turn (newest-first:reg have) en-intent:reg)]
  ==
::  +serve-intent-act: an organizer's tags, flag or note on one. Checked
::  here so a bad one is told why; the writer checks it again.
::
++  serve-intent-act
  |=  [eyre-id=@ta id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  ;<  cur=(unit intent:reg)  bind:m  (find-intent 1 ?:((ok-rid:reg id) id %$))
  ?~  cur  (send-err eyre-id 404 'no such intention')
  =/  got  (intent-change u.cur jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'intent-set']  ['id' s+id]  ['by' s+by]
        ['tags' a+(turn tags.p.got |=(t=@t `json`s+t))]
        ['flag' s+flag.p.got]  ['notes' s+notes.p.got]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  (send-json eyre-id 200 (en-intent:reg p.got))
::  +serve-reg: the pilgrim's view of their own registration
::
++  serve-reg
  |=  [eyre-id=@ta rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  j=json
    %-  en-reg-pilgrim:reg
    [u.cur (fees-total:reg s u.cur) (position-of:reg regs u.cur)]
  ?.  ?=([%o *] j)  (send-json eyre-id 200 j)
  =/  extra=(map @t json)
    %-  malt
    ^-  (list [@t json])
    :~  ['changes_open' b+(changes-open:reg s now)]
        ['mode' s+mode.s]
        ['lapsed' b+!(counted:reg s u.cur now)]
    ==
  (send-json eyre-id 200 [%o (~(uni by p.j) extra)])
::  +serve-edit: a change to an active registration. A pilgrim is held
::  to the cutoff; an organizer is not. Room is checked against the
::  tree without this registration, so a party may grow only into free
::  spots and a sold-out social stays sold out.
::
++  owe-again
  |=  [s=settings:reg r=reg:reg by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  &(=(%complete status.r) (gth (owed:reg s r) 0))  (pure:m ~)
  ;<  *  bind:m
    %-  poke-writer
    %-  pairs:enjs:format
    :~  ['op' s+'advance']  ['rid' s+id.r]  ['to' s+'payment']  ['by' s+by]
        ['what' s+'the fee rose above what was paid: the difference is due']
    ==
  (pure:m ~)
::  +serve-edit: a change to a live registration, by the pilgrim holding
::  the token or by an organizer.
::
++  serve-edit
  |=  [eyre-id=@ta rid=@t tok=@t jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m
    ?:  (is-admin by)  (find-reg 1 ?:((ok-rid:reg rid) `@ta`rid %$))
    (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ?.  (active:reg u.cur)  (send-err eyre-id 409 'not active')
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ?:  &(=('pilgrim' by) !(changes-open:reg s now))  (send-err eyre-id 403 'changes closed')
  =/  got  (de-input:reg jon &)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  dup=(unit reg:reg)  (dup-of regs email.contact.p.got id.u.cur)
  ?^  dup
    %^  send-json  eyre-id  409
    (pairs:enjs:format ~[['error' s+'email: already registered'] ['code' s+'duplicate']])
  =/  c=counts:reg  (tally:reg s (without regs id.u.cur) now)
  =/  sold=(unit @t)  (socials-ok:reg s c people.p.got people.u.cur)
  ?^  sold  (send-err eyre-id 400 u.sold)
  ::  Only an edit that ADDS walkers is judged against the track cap,
  ::  for the same reason +socials-ok takes `was`: a track can be over
  ::  its cap - +do-promote checks none of them - and while it is,
  ::  asking "would this party fit if it were new?" refuses every edit
  ::  to every party on that track, including one changing nothing but
  ::  a Mass. They already hold their places; this is about the ones
  ::  they are asking to add.
  ::
  ::  A track change is judged in full: the places move from one cap to
  ::  the other, so nothing is already held on the one being joined.
  =/  grew=?
    ?|  !=(track.u.cur track.p.got)
        %+  gth
          (walkers:reg track.p.got people.p.got)
        (walkers:reg track.u.cur people.u.cur)
    ==
  ?:  ?&  !=(%waitlist status.u.cur)
          grew
          ::  at-capacity cleared on purpose, exactly as +room-for does.
          ::  It holds NEWCOMERS out; a registration that already exists
          ::  changing its own details is not one.
          =(%waitlist (decide-submit:reg s(at-capacity [| |]) c track.p.got people.p.got))
      ==
    (send-err eyre-id 409 'people: no room for the added people')
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'edit']  ['rid' s+id.u.cur]  ['input' jon]  ['by' s+by]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  =/  after=reg:reg  (with-input:reg u.cur p.got)
  ::  adding a person raises the fee above what was taken. Saying so is
  ::  not enough: the registration goes back to the payment step, which
  ::  is the only door in this app that money comes through.
  ;<  ~  bind:m  (owe-again s after by)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ok' b+&]
      ['fees_before' (en-num:reg (fees-total:reg s u.cur))]
      ['fees' (en-num:reg (fees-total:reg s after))]
      ['owing' (en-num:reg (owed:reg s after))]
  ==
++  serve-cancel
  |=  [eyre-id=@ta rid=@t tok=@t jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m
    ?:  (is-admin by)  (find-reg 1 ?:((ok-rid:reg rid) `@ta`rid %$))
    (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ?.  (transition-ok:reg status.u.cur %cancelled)  (send-err eyre-id 409 'cannot cancel')
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ?:  &(=('pilgrim' by) !(changes-open:reg s now))  (send-err eyre-id 403 'changes closed')
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'cancel']  ['rid' s+id.u.cur]  ['by' s+by]  ['note' s+(gs:reg jon 'note')]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ;<  *  bind:m  (send-mail u.cur 'cancelled' 'email.cancelled' (mail-vars u.cur 0 '') by)
  (send-ok eyre-id)
::  +lapse-to-waitlist: a hold that aged out while the track filled.
::  The route reads the tree, decides, and tells the writer where the
::  registration lands on the wait list.
::
++  lapse-to-waitlist
  |=  [eyre-id=@ta s=settings:reg regs=(list reg:reg) r=reg:reg now=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  c=counts:reg  (tally:reg s (without regs id.r) now)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'advance']  ['rid' s+id.r]  ['to' s+'waitlist']  ['by' s+'pilgrim']
        ['what' s+'hold lapsed, wait listed']
        ['position' (en-num:reg +(waitlist.c))]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  %^  send-json  eyre-id  409
  %-  pairs:enjs:format
  :~  ['error' s+'the track filled while your registration waited']
      ['code' s+'waitlist']
  ==
::  +serve-sign: the waiver step. In stub mode it completes itself; in
::  live mode the pilgrim adopts the terms and the ship records which
::  wording they were shown.
::
++  serve-sign
  |=  [eyre-id=@ta rid=@t tok=@t jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ?.  =(%waiver status.u.cur)  (send-err eyre-id 409 'not at the waiver step')
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  now=@da  bind:m  get-time:io
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ?.  (room-for:reg s regs u.cur now)
    (lapse-to-waitlist eyre-id s regs u.cur now)
  ::  Stub mode signs for the pilgrim, as it always has, so the gate and
  ::  a rehearsal never open the dialog. Live, the pilgrim adopts the
  ::  terms themselves: the page sends back the hash of the text it
  ::  showed, and this refuses a hash that is not the text the ship now
  ::  holds, because the words are an organizer's to edit at any moment.
  =/  live=?  =(%live mode.s)
  ;<  hash=@t  bind:m  ?.(live (pure:(fiber:fiber:nexus ,@t) '') waiver-hash)
  ?:  live
    ?.  (gb:reg jon 'agreed')
      (send-err eyre-id 400 'agreed: the terms must be agreed to')
    =/  saw=@t  (gs:reg jon 'text_hash')
    ?.  =(saw hash)
      %^  send-json  eyre-id  409
      (pairs:enjs:format ~[['error' s+'the terms changed'] ['code' s+'stale']])
    (finish-waiver eyre-id u.cur %adopt hash 'adopted the waiver')
  (finish-waiver eyre-id u.cur %stub '' 'signed the waiver (stub)')
::  +waiver-hash: the fingerprint of the terms as the ship holds them
::
++  waiver-hash
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  =/  cj=json  (with-starter:reg raw-cj)
  (pure:m (hash-text:reg (gs:reg cj 'waiver.text')))
::  +finish-waiver: the one place the waiver is recorded and the
::  registration moves on, whichever way it was signed
::
++  finish-waiver
  |=  [eyre-id=@ta r=reg:reg method=@tas envelope=@t what=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  to=@tas  (after-waiver:reg r)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'advance']  ['rid' s+id.r]  ['to' s+to]  ['by' s+'pilgrim']
        ['what' s+what]
        :-  'waiver'
        %-  pairs:enjs:format
        ~[['method' s+method] ['envelope' s+envelope] ['status' s+'completed']]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 503 'the ship is recovering; try again')
  (send-json eyre-id 200 (pairs:enjs:format ~[['next' s+to]]))
::  +fetch: one outbound request, with a deadline.
::
::  Both the request and the timer are soft on purpose. A ship whose
::  weir refuses /sys/iris/ or /sys/behn/ vetoes the poke, and the veto
::  arrives here as an input: this arm answers [0 ''] and the caller
::  tells the pilgrim the provider is unreachable. It never spins and it
::  never crashes the fiber, which is the rule the rest of the app keeps.
::
++  fetch
  |=  [wire=@ta wait=@dr =request:http]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  ;<  t0=@da  bind:m  get-time:io
  ;<  ~  bind:m  (send-request:io request)
  ;<  ~  bind:m  (set-timer:io /[wire] (add t0 wait))
  ;<  r=(unit client-response:iris)  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %veto *]  [%done ~]
        [~ %poke * *]
      ?:  =([/ %timer-wake] p.sage.u.in)
        ?.(=(/[wire] !<(path q.sage.u.in)) [%skip ~] [%done ~])
      ?.  =([/ %http-response] p.sage.u.in)  [%skip ~]
      =/  resp=client-response:iris  !<(client-response:iris q.sage.u.in)
      ?:(?=(%cancel -.resp) [%done ~] [%done `resp])
    ==
  ;<  ~  bind:m  (cancel-timer:io /[wire])
  ?~  r  (pure:m [0 ''])
  ?.  ?=(%finished -.u.r)  (pure:m [0 ''])
  =/  body=@t  ?~(full-file.u.r '' q.data.u.full-file.u.r)
  (pure:m [status-code.response-header.u.r body])
::  +site-url: where this app answers from, with no trailing slash.
::  Every emailed link and every Stripe return is built from it, so a
::  wrong one here sends pilgrims to a dead domain.
::
++  site-url
  |=  sj=json
  ^-  @t
  ::  raw is deliberately NOT narrowed with ?~: +rear and +scag are wet
  ::  and rebind the list to its own tail, which a narrowed type refuses
  =/  raw=tape  (trip (gs:reg sj 'public_url'))
  =/  n=@ud  (lent raw)
  ?:  =(0 n)  ''
  ?:(=('/' (rear raw)) (crip (scag (dec n) raw)) (crip raw))
::  +unix-secs: what Stripe means by a time
::
++  unix-secs  |=(t=@da ^-(@ud (div (sub t ~1970.1.1) ~s1)))
::  +stripe-key: the secret key, or '' when the organizers have not set one
::
++  stripe-key  |=(sj=json ^-(@t (gs:reg (gj:reg sj 'stripe') 'secret_key')))
::  +serve-pay: the payment step. In stub mode the ship marks it paid
::  itself; in live mode it opens a Stripe Checkout session and hands
::  the page the url to send the pilgrim to.
::
++  serve-pay
  |=  [eyre-id=@ta rid=@t tok=@t jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ?:  =(%assistance status.u.cur)  (send-err eyre-id 409 'awaiting the assistance decision')
  ?.  =(%payment status.u.cur)  (send-err eyre-id 409 'not at the payment step')
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  now=@da  bind:m  get-time:io
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ::  a registration standing here a second time has already paid: it
  ::  keeps its place whatever the caps say
  ?.  |((room-for:reg s regs u.cur now) (gth amount.payment.u.cur 0))
    (lapse-to-waitlist eyre-id s regs u.cur now)
  ::  what is charged is what is still owed, not the whole fee: a
  ::  registration standing here for a second time has already paid once
  =/  fees=@ud  (owed:reg s u.cur)
  ?:  =(%live mode.s)
    (start-checkout eyre-id u.cur fees (fall (gn:reg jon 'amount') fees) now)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'advance']  ['rid' s+id.u.cur]  ['to' s+'complete']  ['by' s+'pilgrim']
        ['what' s+'paid (stub)']
        :-  'payment'
        %-  pairs:enjs:format
        :~  ['method' s+'stub']  ['amount' (en-num:reg (add amount.payment.u.cur fees))]
            ['gift' (en-num:reg gift.payment.u.cur)]  ['ref' s+'stub']
        ==
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ;<  *  bind:m
    (send-mail u.cur 'confirmation' 'email.confirmation' (mail-vars u.cur 0 '') 'pilgrim')
  (send-json eyre-id 200 (pairs:enjs:format ~[['next' s+'complete']]))
::  +serve-ask-assist: the pilgrim's own request for help, from the
::  payment step. The organizers answer it in the backoffice exactly as
::  they answer one made on the form.
::
++  serve-ask-assist
  |=  [eyre-id=@ta rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ::  asking twice is not an error; they are already where they asked to be
  ?:  =(%assistance status.u.cur)
    (send-json eyre-id 200 (pairs:enjs:format ~[['next' s+'assistance']]))
  ?.  =(%payment status.u.cur)  (send-err eyre-id 409 'not at the payment step')
  =/  pk=json
    (pairs:enjs:format ~[['op' s+'ask-assist'] ['rid' s+id.u.cur] ['by' s+'pilgrim']])
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 503 'the ship is recovering; try again')
  (send-json eyre-id 200 (pairs:enjs:format ~[['next' s+'assistance']]))
::  +start-checkout: the Stripe Checkout session. Anything the pilgrim
::  pays above the registration fee is a second line item, so the gift
::  and the fee stay apart in Stripe's own reporting as well as here.
::
++  start-checkout
  |=  [eyre-id=@ta r=reg:reg fees=@ud amount=@ud now=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?:  (lth amount fees)  (send-err eyre-id 400 'amount: below the registration fee')
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  key=@t  (stripe-key sj)
  ?:  =('' key)  (send-err eyre-id 503 'no Stripe key is set: tell the organizers')
  =/  site=@t  (site-url sj)
  ?:  =('' site)  (send-err eyre-id 503 'no public url is set: tell the organizers')
  =/  gift=@ud  (sub amount fees)
  =/  lines=(list [name=@t cents=@ud])
    ;:  weld
      ~[['Baby Steps Camino registration' fees]]
      ?:(=(0 gift) ~ ~[['Gift to the Baby Steps Camino' gift]])
    ==
  =/  back=@t  (rap 3 ~[site '/apps/register/pay/return?rid=' id.r '&t=' token.r '&sid={CHECKOUT_SESSION_ID}'])
  =/  quit=@t  (rap 3 ~[site '/apps/register/#next/' id.r '/' token.r])
  =/  body=@t
    %-  form-body:hut
    %-  checkout-body:stripe
    [id.r email.contact.r lines back quit (add (unix-secs now) 3.600)]
  ;<  res=[status=@ud body=@t]  bind:m
    %^  fetch  %stripe  ~m2
    :^  %'POST'  (cat 3 api:stripe '/checkout/sessions')  (headers:stripe key)
    `(as-octs:mimes:html body)
  ?.  =(200 status.res)
    (send-err eyre-id 502 'Stripe would not open a payment page; try again in a minute')
  =/  got  (read-session:stripe body.res)
  ?~  got  (send-err eyre-id 502 'Stripe answered something this app could not read')
  ?:  =('' url.u.got)  (send-err eyre-id 502 'Stripe sent no payment page')
  (send-json eyre-id 200 (pairs:enjs:format ~[['url' s+url.u.got]]))
::  +settle-session: what a paid session does to a registration. Called
::  from the pilgrim's return and from the webhook, and safe to run
::  twice: a registration already past the payment step is left alone.
::
++  settle-session
  |=  [sid=@t rid=@t]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ::  +unsettled: a paid session the ship could not write down. Money has
  ::  moved and nothing else records it, so it goes in the ring where the
  ::  Backup page shows it. The quiet exits below it are the ordinary
  ::  ones: a session that is not paid, or a registration already past
  ::  the payment step because the other of the two ways in got there
  ::  first.
  =/  unsettled
    |=  [rid=@t why=@t]
    ^-  form:m
    ;<  *  bind:m
      %-  poke-writer
      %-  pairs:enjs:format
      :~  ['op' s+'note']  ['what' s+'stripe.unsettled']  ['ok' b+|]
          ['why' s+(rap 3 ~[why ' (session ' sid ')'])]
          ['by' s+'stripe']  ['rid' s+rid]
      ==
    (pure:m |)
  ?:  =('' sid)  (pure:m |)
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  key=@t  (stripe-key sj)
  ?:  =('' key)  (unsettled rid 'no Stripe key is set')
  ;<  res=[status=@ud body=@t]  bind:m
    %^  fetch  %stripe  ~m2
    [%'GET' (rap 3 ~[api:stripe '/checkout/sessions/' sid]) (headers:stripe key) ~]
  ?.  =(200 status.res)
    (unsettled rid (cat 3 'Stripe would not say what happened; status ' (crip (a-co:co status.res))))
  =/  got  (read-session:stripe body.res)
  ?~  got  (unsettled rid 'Stripe answered something this app could not read')
  ?.  paid.u.got  (pure:m |)
  ::  only Stripe says whose registration this was
  ?:  =('' rid.u.got)  (unsettled rid 'Stripe named no registration')
  ?:  &(!=('' rid) !=(rid rid.u.got))
    (unsettled rid 'Stripe named a different registration')
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 ?:((ok-rid:reg rid.u.got) `@ta`rid.u.got %$))
  ?~  cur  (unsettled rid.u.got 'no such registration')
  ?.  =(%payment status.u.cur)  (pure:m |)
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ::  owed, not the whole fee: this session paid the difference, and the
  ::  amounts below add to what an earlier one already put on the record
  =/  fees=@ud  (owed:reg s u.cur)
  =/  gift=@ud  ?:((gth total.u.got fees) (sub total.u.got fees) 0)
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'advance']  ['rid' s+id.u.cur]  ['to' s+'complete']  ['by' s+'pilgrim']
        ['what' s+'paid by card']
        :-  'payment'
        %-  pairs:enjs:format
        :~  ['method' s+'stripe']
            ['amount' (en-num:reg (add amount.payment.u.cur (sub total.u.got gift)))]
            ['gift' (en-num:reg (add gift.payment.u.cur gift))]  ['ref' s+id.u.got]
        ==
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (unsettled id.u.cur 'the writer would not record the payment')
  ;<  *  bind:m
    (send-mail u.cur 'confirmation' 'email.confirmation' (mail-vars u.cur 0 '') 'pilgrim')
  (pure:m &)
::  +serve-pay-return: where Stripe sends the pilgrim back. The query
::  string is not believed: the session id in it is only a question to
::  ask Stripe. Either way the pilgrim lands back on their own page.
::
++  serve-pay-return
  |=  [eyre-id=@ta rid=@t tok=@t sid=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ;<  *  bind:m  (settle-session sid rid)
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  heads=(list [@t @t])
    ~[['location' (rap 3 ~[(site-url sj) '/apps/register/#next/' rid '/' tok])]]
  (send-simple:srv eyre-id [[302 heads] ~])
::  +serve-stripe-hook: the same settlement, asked for by Stripe rather
::  than by the pilgrim's browser, for the pilgrim who closed the tab.
::  The body is read for one thing only, the session id, so there is
::  nothing in it worth signing. It always answers 200, so Stripe stops.
::
++  serve-stripe-hook
  |=  [eyre-id=@ta body=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  sid=(unit @t)  (webhook-sid:stripe body)
  ;<  *  bind:m
    ?~  sid  (pure:m ~)
    ;<  *  bind:m  (settle-session u.sid '')
    (pure:m ~)
  (send-ok eyre-id)
::  +serve-stripe-check: whether the stored key is a test key or a live
::  one. The ship masks the key on read and must, so this is the only
::  way an organizer can tell which one they pasted in.
::
++  serve-stripe-check
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  key=@t  (stripe-key sj)
  ?:  =('' key)  (send-json eyre-id 200 (pairs:enjs:format ~[['set' b+|]]))
  ;<  res=[status=@ud body=@t]  bind:m
    %^  fetch  %stripe  ~m2
    [%'GET' (cat 3 api:stripe '/balance') (headers:stripe key) ~]
  =/  live=(unit ?)  (read-livemode:stripe body.res)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['set' b+&]
      ['status' (en-num:reg status.res)]
      ['ok' b+?=(^ live)]
      ['livemode' ?~(live ~ b+u.live)]
  ==
::  +serve-resend: the manage link to an address that has a registration.
::  Answers the same whether or not one exists. Phase 2 sends the mail;
::  here the outcome is noted in the ring.
::
++  serve-resend
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  email=@t  (gs:reg jon 'email')
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  hit=(unit reg:reg)  (dup-of regs email '')
  ;<  *  bind:m
    ?~  hit
      ;<  *  bind:m
        %-  poke-writer
        %-  pairs:enjs:format
        :~  ['op' s+'note']  ['what' s+'resend-link']  ['ok' b+|]
            ['why' s+'no active registration']  ['by' s+'pilgrim']  ['rid' s+'']
        ==
      (pure:m ~)
    ;<  *  bind:m  (send-mail u.hit 'manage' 'email.manage' (mail-vars u.hit 0 '') 'pilgrim')
    (pure:m ~)
  (send-ok eyre-id)
::  ==  the owner's routes
::
++  serve-regs
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  all=(map @ta json)  bind:m  (load-sigs 1)
  ;<  now=@da  bind:m  get-time:io
  =/  c=counts:reg  (tally:reg s regs now)
  =/  row
    |=  r=reg:reg
    ^-  json
    =/  ok=(list ?)  (signed-of r all)
    %+  put-keys  (en-row:reg r (fees-total:reg s r) (position-of:reg regs r))
    ~[['unsigned' (en-num:reg (lent (skip ok |=(o=? o))))]]
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['regs' a+(turn regs row)]
      :-  'counts'
      %-  pairs:enjs:format
      :~  ['full' (en-num:reg full.c)]  ['bambino' (en-num:reg bambino.c)]
          ['social_fri' (en-num:reg social-fri.c)]  ['social_sat' (en-num:reg social-sat.c)]
          ['late' (en-num:reg late.c)]  ['waitlist' (en-num:reg waitlist.c)]
      ==
      :-  'caps'
      %-  pairs:enjs:format
      :~  ['full' (en-num:reg full.caps.s)]  ['bambino' (en-num:reg bambino.caps.s)]
          ['social_fri' (en-num:reg social-fri.caps.s)]  ['social_sat' (en-num:reg social-sat.caps.s)]
          ['late_adds' (en-num:reg late.caps.s)]  ['party' (en-num:reg max-party:reg)]
      ==
      ['now' (en-time:reg now)]
      ::  which parties have a fee an organizer set by hand, so the page
      ::  can show that the figure is a decision and not a sum. Organizer
      ::  route only: this never goes out on the public status.
      :-  'fee_overrides'
      :-  %o
      %-  ~(gas by *(map @t json))
      %+  turn  ~(tap by owed.s)
      |=([k=@ta v=@ud] [`@t`k (en-num:reg v)])
  ==
++  serve-admin-reg
  |=  [eyre-id=@ta rid=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 ?:((ok-rid:reg rid) `@ta`rid %$))
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.u.cur)
  %^  send-json  eyre-id  200
  %+  put-keys  (en-reg:reg u.cur (fees-total:reg s u.cur) (position-of:reg regs u.cur))
  :~  ['waivers' (en-sign-people:reg u.cur sigs)]
      ['sigs' a+(turn sigs en-sig:reg)]
      ['doc' s+(pdf-hash:reg waiver-pdf)]
  ==
::  +serve-admin-act: an organizer's action on one registration, named
::  by op. Each op's status rule is checked here, so the page gets a
::  409 with a reason rather than a silent refusal in the ring.
::
++  serve-admin-act
  |=  [eyre-id=@ta rid=@t jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  op=@t  (gs:reg jon 'op')
  ?:  =('edit' op)  (serve-edit eyre-id rid '' (gj:reg jon 'input') by)
  ?:  =('cancel' op)  (serve-cancel eyre-id rid '' jon by)
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 ?:((ok-rid:reg rid) `@ta`rid %$))
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ?:  =('resend' op)  (serve-resend-template eyre-id u.cur jon)
  =/  r=reg:reg  u.cur
  =/  meth=@t  (gs:reg jon 'method')
  ?:  &(=('promote' op) !=(%waitlist status.r))  (send-err eyre-id 409 'not on the wait list')
  ?:  &(=('assist' op) !=(%assistance status.r))  (send-err eyre-id 409 'not awaiting assistance')
  ?:  &(=('fee-due' op) !=(%complete status.r))  (send-err eyre-id 409 'not a complete registration')
  ?:  &(=('fee-due' op) !=(%assistance method.payment.r))
    (send-err eyre-id 409 'the fee was not waived, so there is nothing to undo')
  ::  the waiver step too: its box is nobody's signature (each walker
  ::  signs their own), and a party split out of another was paid for
  ::  there, so an organizer completes it by recording the payment
  ?:  &(=('pay' op) !?=(?(%waiver %payment %assistance) status.r))
    (send-err eyre-id 409 'not awaiting payment')
  ?:  &(=('pay' op) !?=(?(%check %cash %other) meth))
    (send-err eyre-id 400 'method: check, cash or other')
  ?:  &(=('waiver-paper' op) !(active:reg r))  (send-err eyre-id 409 'not active')
  ?:  &(=('paper' op) !(active:reg r))  (send-err eyre-id 409 'not active')
  ?:  &(=('paper' op) !(lth (fall (gn:reg jon 'i') 999) (lent people.r)))
    (send-err eyre-id 400 'i: no such person in this party')
  ?:  &(=('owed' op) !(active:reg r))  (send-err eyre-id 409 'not active')
  ::  Checked here, like the payment method above, so the organizer gets
  ::  a reason rather than a silent refusal in the ring. And because the
  ::  poke below defaults a missing amount to nothing: without this, a
  ::  figure that did not parse would quietly set the fee to zero.
  ?:  ?&(=('owed' op) !(gb:reg jon 'clear') ?=(~ (gn:reg jon 'amount')))
    (send-err eyre-id 400 'amount: a whole number of cents, or clear')
  ?:  ?&(=('owed' op) (gth (fall (gn:reg jon 'amount') 0) 1.000.000))
    (send-err eyre-id 400 'amount: over $10,000')
  ?:  &(=('refund' op) =(%none method.payment.r))  (send-err eyre-id 409 'no payment to refund')
  ?:  &(=('reinstate' op) !=(%cancelled status.r))  (send-err eyre-id 409 'not cancelled')
  ?:  &(=('reinstate' op) =(%$ prior.r))  (send-err eyre-id 409 'nothing to reinstate to')
  =/  pk=(unit json)
    ?:  =('promote' op)
      `(pairs:enjs:format ~[['op' s+'promote'] ['rid' s+id.r] ['by' s+by]])
    ?:  =('assist' op)
      `(pairs:enjs:format ~[['op' s+'assist'] ['rid' s+id.r] ['by' s+by] ['approve' b+(gb:reg jon 'approve')]])
    ?:  =('fee-due' op)
      `(pairs:enjs:format ~[['op' s+'fee-due'] ['rid' s+id.r] ['by' s+by]])
    ?:  =('pay' op)
      :-  ~
      %-  pairs:enjs:format
      :~  ['op' s+'pay']  ['rid' s+id.r]  ['by' s+by]  ['method' s+meth]
          ['amount' (en-num:reg (fall (gn:reg jon 'amount') 0))]
          ['gift' (en-num:reg (fall (gn:reg jon 'gift') 0))]
          ['ref' s+(gs:reg jon 'ref')]  ['note' s+(gs:reg jon 'note')]
      ==
    ?:  =('waiver-paper' op)
      `(pairs:enjs:format ~[['op' s+'set-waiver'] ['rid' s+id.r] ['by' s+by]])
    ::  one person's paper waiver, which an organizer has in hand
    ?:  =('paper' op)
      =/  p=person:reg  (snag (fall (gn:reg jon 'i') 0) people.r)
      :-  ~
      %+  en-sign-op  id.r
      :*  first.p  last.p  child.p  %paper  (rap 3 ~[first.p ' ' last.p])  ''
          *@da  by  ''  ''  (pdf-hash:reg waiver-pdf)  ''
      ==
    ?:  =('refund' op)
      `(pairs:enjs:format ~[['op' s+'refund'] ['rid' s+id.r] ['by' s+by] ['note' s+(gs:reg jon 'note')]])
    ?:  =('exempt' op)
      `(pairs:enjs:format ~[['op' s+'exempt'] ['rid' s+id.r] ['by' s+by] ['on' b+(gb:reg jon 'on')]])
    ?:  =('reinstate' op)
      `(pairs:enjs:format ~[['op' s+'reinstate'] ['rid' s+id.r] ['by' s+by]])
    ?:  =('note' op)
      `(pairs:enjs:format ~[['op' s+'set-notes'] ['rid' s+id.r] ['by' s+by] ['notes' s+(gs:reg jon 'notes')]])
    ::  the fee for one party, by hand. 'clear' puts the computed one
    ::  back; otherwise 'amount' is cents, and 0 is a real answer
    ?:  =('owed' op)
      :-  ~
      %-  pairs:enjs:format
      :~  ['op' s+'set-owed']  ['rid' s+id.r]  ['by' s+by]
          ['clear' b+(gb:reg jon 'clear')]
          ['amount' (en-num:reg (fall (gn:reg jon 'amount') 0))]
      ==
    ~
  ?~  pk  (send-err eyre-id 400 'op: not an organizer op this ship knows')
  ;<  err=(unit tang)  bind:m  (poke-writer u.pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ::  the four organizer ops the pilgrim hears about. The rest are
  ::  bookkeeping and send nothing.
  =/  tpl=@t
    ?:  =('promote' op)  'promoted'
    ?:  =('assist' op)  ?:((gb:reg jon 'approve') 'assistance_approved' 'assistance_declined')
    ?:  =('pay' op)  'confirmation'
    ''
  ;<  *  bind:m
    ?:  =('' tpl)  (pure:m ~)
    ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
    ;<  *  bind:m
      %-  send-mail
      :^  r  tpl  (cat 3 'email.' tpl)
      :-  (mail-vars r (position-of:reg regs r) '')
      by
    (pure:m ~)
  (send-ok eyre-id)
++  serve-doc
  |=  [eyre-id=@ta name=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / name))
  ::  a release may add strings this ship has never stored, so the copy
  ::  document is answered with those filled in
  =/  out=json  ?:(=(%'copy.json' name) (with-starter:reg doc) doc)
  (send-json eyre-id 200 out)
::  +serve-log: the audit ring, newest last, as the writer keeps it.
::  Until now nothing showed it, so an email the provider refused was
::  recorded and then invisible. It is the owner's, like every other
::  admin route.
::
++  serve-log
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 /tr %log))
  (send-json eyre-id 200 ?:(?=([%a *] doc) doc a+~))
++  serve-settings
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'settings.json'))
  (send-json eyre-id 200 (mask:reg doc))
::  +serve-set-settings: a masked secret coming back keeps the stored one
::
++  serve-set-settings
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  ;<  old=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  pk=json  (pairs:enjs:format ~[['op' s+'set-settings'] ['doc' (unmask:reg jon old)] ['by' s+by]])
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  (send-ok eyre-id)
++  serve-set-doc
  |=  [eyre-id=@ta op=@t jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  =/  pk=json  (pairs:enjs:format ~[['op' s+op] ['doc' jon] ['by' s+by]])
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  (send-ok eyre-id)
::  +serve-set-copy-key: one copy string, by its key. The page edits a
::  string in place and sends only that one, so an organizer editing
::  the landing never writes over an email somebody else just changed.
::
++  serve-set-copy-key
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  key=@t  (gs:reg jon 'key')
  =/  vj=json  (gj:reg jon 'value')
  ?:  =('' key)  (send-err eyre-id 400 'key: required')
  ::  a request with no value, or a value that is a number or a boolean,
  ::  would store the empty string over a string a pilgrim reads
  ?.  ?=([%s *] vj)  (send-err eyre-id 400 'value: a string is required')
  =/  val=@t  p.vj
  ?:  (over-cap:reg val (copy-cap:reg key))  (send-err eyre-id 400 'value: too long')
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  =/  cj=json  (with-starter:reg raw-cj)
  ?.  (has-key:reg cj key)  (send-err eyre-id 400 'key: not in copy')
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'set-copy-key']  ['key' s+key]  ['value' s+val]  ['by' s+by]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  (send-json eyre-id 200 (pairs:enjs:format ~[['key' s+key] ['value' s+val]]))
::  ==  the organizer's writer ops
::
::  +do-pay: an organizer records a check, cash or another payment. The
::  route checked the status and the method.
::
++  do-pay
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  meth=@t  (gs:reg jon 'method')
  ?.  ?=(?(%check %cash %other) meth)  (refuse 'pay' 'method: check, cash or other')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'pay' 'no such registration')
  ?.  ?=(?(%waiver %payment %assistance) status.u.cur)  (refuse 'pay' 'not awaiting payment')
  =/  paid=payment:reg
    :*  `@tas`meth
        (fall (gn:reg jon 'amount') 0)
        (fall (gn:reg jon 'gift') 0)
        `now
        (gs:reg jon 'ref')
        |
        (end [3 max-notes:reg] (gs:reg jon 'note'))
    ==
  =/  what=@t  (cat 3 'payment recorded: ' meth)
  =/  r=reg:reg  (set-status:reg u.cur(payment paid) %complete by what now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'pay' & meth by rid)
  (pure:m &)
::  +do-set-waiver: a waiver signed on paper. At the waiver step it also
::  advances; anywhere else only the record changes.
::
++  do-set-waiver
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'set-waiver' 'no such registration')
  ?.  (active:reg u.cur)  (refuse 'set-waiver' 'not active')
  =/  base=reg:reg  u.cur(waiver [%paper '' %completed `now])
  =/  what=@t  'waiver signed on paper'
  =/  r=reg:reg
    ?.  =(%waiver status.base)  (note-hist:reg base by what now)
    (set-status:reg base (after-waiver:reg base) by what now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'set-waiver' & status.r by rid)
  (pure:m &)
::  +do-refund: the money went back. The status does not move: the spot
::  is freed by a cancel, not by a refund.
::
++  do-refund
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'refund' 'no such registration')
  ?:  =(%none method.payment.u.cur)  (refuse 'refund' 'no payment to refund')
  =/  note=@t  (end [3 max-notes:reg] (gs:reg jon 'note'))
  =/  was=@t  note.payment.u.cur
  =/  joined=@t
    ?:  =('' note)  was
    ?:  =('' was)  note
    (rap 3 was '; ' note ~)
  =/  p=payment:reg  payment.u.cur
  =/  p2=payment:reg  p(refunded &, note (end [3 max-notes:reg] joined))
  =/  r=reg:reg  (note-hist:reg u.cur(payment p2) by 'refunded' now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'refund' & '' by rid)
  (pure:m &)
::  +do-exempt: the organizer's mark. An exempt party holds no spot on
::  its track and none in the late-add pool.
::
++  do-exempt
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  on=?  (gb:reg jon 'on')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'exempt' 'no such registration')
  =/  what=@t  ?:(on 'marked exempt' 'exempt cleared')
  =/  r=reg:reg  (note-hist:reg u.cur(exempt on) by what now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'exempt' & what by rid)
  (pure:m &)
::  +do-reinstate: a cancel undone, back to the status it left
::
++  do-reinstate
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'reinstate' 'no such registration')
  =/  got=(unit reg:reg)  (reinstate:reg u.cur by now)
  ?~  got  (refuse 'reinstate' 'cannot reinstate')
  =/  r=reg:reg  u.got(prior %$)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'reinstate' & status.r by rid)
  (pure:m &)
::  +do-set-notes: the organizers' private note on a registration
::
++  do-set-notes
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'set-notes' 'no such registration')
  =/  notes=@t  (end [3 max-notes:reg] (gs:reg jon 'notes'))
  =/  r=reg:reg  (note-hist:reg u.cur(notes notes) by 'notes changed' now)
  ;<  ~  bind:m  (write-reg 0 r |)
  ;<  ~  bind:m  (note-rid 'set-notes' & '' by rid)
  (pure:m &)
::  +do-mail-sent: a history line saying an email went out, and nothing
::  else. The morning check-in mail reads these lines to skip a party
::  that already has its link.
::
++  do-mail-sent
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  what=@t  (end [3 64] (gs:reg jon 'what'))
  ?:  =('' what)  (refuse 'mail-sent' 'what: required')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'mail-sent' 'no such registration')
  ;<  ~  bind:m  (write-reg 0 (note-hist:reg u.cur by what now) |)
  ::  no beacon: the line is read by the next press, not by a live view,
  ::  and a hundred bumps in a burst would have every phone on the beach
  ::  re-reading the roster a hundred times
  (pure:m |)
::  +do-add: an organizer's manual registration. No window and no cap:
::  the organizer looked. The waiver and the payment the organizer took
::  on the spot are applied in this one op, each with its history line.
::
++  do-add
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ?:  =('' rid)  (refuse 'add' 'rid: bad')
  =/  by=@t  (by-of jon)
  =/  got  (de-input:reg (gj:reg jon 'input') &)
  ?:  ?=(%| -.got)  (refuse 'add' p.got)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?^  cur  (refuse 'add' 'rid: taken')
  =/  base=reg:reg  (new-reg:reg rid (gs:reg jon 'token') %admin p.got now)
  =/  held=reg:reg
    (set-status:reg base(exempt (gb:reg jon 'exempt')) %waiver by 'added by organizer' now)
  =/  paper=?  (gb:reg jon 'waiver_paper')
  =/  signed=reg:reg
    ?.  paper  held
    =/  w=reg:reg  held(waiver [%paper '' %completed `now])
    (set-status:reg w (after-waiver:reg w) by 'waiver signed on paper' now)
  =/  pj=json  (gj:reg jon 'paid')
  =/  meth=@t  (gs:reg pj 'method')
  =/  can-pay=?
    ?&  ?=([%o *] pj)
        ?=(?(%check %cash %other) meth)
        ?=(?(%payment %assistance) status.signed)
    ==
  =/  r=reg:reg
    ?.  can-pay  signed
    =/  paid=payment:reg
      :*  `@tas`meth
          (fall (gn:reg pj 'amount') 0)
          (fall (gn:reg pj 'gift') 0)
          `now
          (gs:reg pj 'ref')
          |
          (end [3 max-notes:reg] (gs:reg pj 'note'))
      ==
    =/  what=@t  (cat 3 'payment recorded: ' meth)
    (set-status:reg signed(payment paid) %complete by what now)
  ;<  ~  bind:m  (write-reg 0 r &)
  ;<  ~  bind:m  (note-rid 'add' & status.r by rid)
  (pure:m &)
::  +do-restore: a backup applied. Every registration in the bundle is
::  written, fresh or over the one that is there, with a history line.
::  The three documents are replaced, with a masked secret keeping the
::  stored one. With wipe, a registration the bundle does not name is
::  culled, which is the true restore.
::
++  do-restore
  |=  n=*
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got=(unit [wipe=? by=@t b=bundle:reg])  (mole |.(;;([? @t bundle:reg] n)))
  ?~  got  (refuse 'restore' 'the bundle did not read')
  =/  wipe=?  wipe.u.got
  =/  by=@t  by.u.got
  =/  b=bundle:reg  b.u.got
  ;<  now=@da  bind:m  get-time:io
  ;<  have=(list reg:reg)  bind:m  (load-regs 0)
  =/  here=(set @ta)  (sy (turn have |=(r=reg:reg id.r)))
  =/  keep=(set @ta)  (sy (turn regs.b |=(r=reg:reg id.r)))
  =/  dead=(list @ta)
    (skim (turn have |=(r=reg:reg id.r)) |=(i=@ta !(~(has in keep) i)))
  =/  marked=(list reg:reg)
    (turn regs.b |=(r=reg:reg (note-hist:reg r by 'restored from backup' now)))
  ;<  ~  bind:m  (restore-regs here marked)
  ;<  ~  bind:m  (put-doc %'settings.json' settings.b &)
  ;<  ~  bind:m  (put-doc %'copy.json' copy.b |)
  ;<  ~  bind:m  (put-doc %'counts.json' counts.b |)
  =/  doomed=(list @ta)  ?:(wipe dead ~)
  ;<  ~  bind:m  (cull-each 0 /regs doomed)
  ::  the intentions only when the bundle carries them. A bundle from
  ::  before them reads as ~ and leaves the ship's own exactly as it is,
  ::  wipe or no wipe: nothing in it says they should go.
  ;<  had=(list intent:reg)  bind:m  (load-intents 0)
  =/  ihere=(set @ta)  (sy (turn had |=(i=intent:reg id.i)))
  ;<  ~  bind:m  (restore-intents ihere (fall intents.b ~))
  =/  idoomed=(list @ta)
    ?~  intents.b  ~
    ?.  wipe  ~
    =/  ikeep=(set @ta)  (sy (turn u.intents.b |=(i=intent:reg id.i)))
    (skip ~(tap in ihere) |=(i=@ta (~(has in ikeep) i)))
  ;<  ~  bind:m  (cull-each 0 /intents idoomed)
  ::  the signatures only when the bundle carries them. They are
  ::  evidence: without wipe a party's records are the union of the
  ::  ship's and the bundle's, so a restore never loses one signed
  ::  since the backup. With wipe the ship becomes the bundle.
  ;<  shad=(map @ta json)  bind:m  (load-sigs 0)
  ;<  ~  bind:m  (restore-sigs wipe shad (fall sigs.b ~))
  =/  sdoomed=(list @ta)
    ?~  sigs.b  ~
    ?.  wipe  ~
    =/  skeep=(set @ta)  (sy (turn u.sigs.b |=([k=@ta *] k)))
    (skip ~(tap in ~(key ^by shad)) |=(i=@ta (~(has in skeep) i)))
  ;<  ~  bind:m  (cull-each 0 /sigs sdoomed)
  =/  culled=@ud  (lent doomed)
  =/  wrote=@t  (crip (a-co:co (lent regs.b)))
  =/  gone=@t  (crip (a-co:co culled))
  =/  iwrote=@t  (crip (a-co:co ?~(intents.b 0 (lent u.intents.b))))
  =/  igone=@t  (crip (a-co:co (lent idoomed)))
  =/  why=@t
    %+  rap  3
    :~  'restored '  wrote  ' registrations, culled '  gone
        '; intentions '  ?~(intents.b 'left alone' (rap 3 ~['restored ' iwrote ', culled ' igone]))
        '; signatures '  ?~(sigs.b 'left alone' (rap 3 ~['restored ' (crip (a-co:co (lent u.sigs.b))) ' parties, culled ' (crip (a-co:co (lent sdoomed)))]))
    ==
  ;<  ~  bind:m  (note-rid 'restore' & why by '')
  (pure:m &)
::  +put-doc: a document a backup carries, written only when the bundle
::  really holds an object. A bundle missing the document, or carrying a
::  JSON null in its place, leaves the stored one alone. With mask, a
::  masked secret coming back keeps the stored value.
::
++  put-doc
  |=  [name=@tas new=json mask=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] new)  (pure:m ~)
  ?.  mask  (over:io (rf 0 / name) [[/ %json] new])
  ;<  old=json  bind:m  (read-json (rf 0 / name))
  (over:io (rf 0 / name) [[/ %json] (unmask:reg new old)])
::  +restore-regs: one write per registration, fresh ones with retention
::
++  restore-regs
  |=  [here=(set @ta) regs=(list reg:reg)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  regs  (pure:m ~)
  ;<  ~  bind:m  (write-reg 0 i.regs !(~(has in here) id.i.regs))
  (restore-regs here t.regs)
::  +restore-intents: one write per intention, fresh ones with retention
::
++  restore-intents
  |=  [here=(set @ta) l=(list intent:reg)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  l  (pure:m ~)
  ;<  ~  bind:m  (write-intent 0 i.l !(~(has in here) id.i.l))
  (restore-intents here t.l)
::  +cull-each: remove each named grub from a directory, best effort
::
++  cull-each
  |=  [up=@ud dir=path names=(list @ta)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  names  (pure:m ~)
  ;<  *  bind:m  (cull-soft:io (rf up dir i.names))
  (cull-each up dir t.names)
::  ==  the backoffice's HTTP helpers
::
::  +send-login: eyre's own login form, so an organizer who opens the
::  link gets asked for the code instead of a bare refusal
::
++  send-login
  |=  [eyre-id=@ta back=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  heads=(list [@t @t])  ~[['location' (cat 3 '/~/login?redirect=' back)]]
  (send-simple:srv eyre-id [[302 heads] ~])
::  +send-download: a file the browser saves
::
++  send-download
  |=  [eyre-id=@ta ctype=@t fname=@t body=octs]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  heads
    :~  ['content-type' ctype]
        ['cache-control' 'no-store']
        ['content-disposition' (rap 3 'attachment; filename="' fname '"' ~)]
    ==
  (send-simple:srv eyre-id [[200 heads] `body])
++  min-date
  |=  l=(list @da)
  ^-  (unit @da)
  ?~  l  ~
  =/  out=@da  i.l
  =/  rest=(list @da)  t.l
  |-  ^-  (unit @da)
  ?~  rest  `out
  $(rest t.rest, out ?:((lth i.rest out) i.rest out))
++  max-date
  |=  l=(list @da)
  ^-  (unit @da)
  ?~  l  ~
  =/  out=@da  i.l
  =/  rest=(list @da)  t.l
  |-  ^-  (unit @da)
  ?~  rest  `out
  $(rest t.rest, out ?:((gth i.rest out) i.rest out))
::  +read-bundle: the tree as a bundle. The settings go out masked, as
::  every settings read does, and a restore unmasks against the stored
::  document, so a backup never carries a secret off the ship.
::
++  read-bundle
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,bundle:reg)
  ^-  form:m
  ;<  regs=(list reg:reg)  bind:m  (load-regs up)
  ;<  sj=json  bind:m  (read-json (rf up / %'settings.json'))
  ;<  cj=json  bind:m  (read-json (rf up / %'copy.json'))
  ;<  nj=json  bind:m  (read-json (rf up / %'counts.json'))
  ;<  ins=(list intent:reg)  bind:m  (load-intents up)
  ;<  all=(map @ta json)  bind:m  (load-sigs up)
  (pure:m [%3 regs (mask:reg sj) cj nj `(newest-first:reg ins) `~(tap by all)])
::  +serve-export: the four downloads
::
++  serve-export
  |=  [eyre-id=@ta which=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=(?(%'people.csv' %'regs.csv' %'intents.csv' %'bundle.json' %'bundle.jam') which)
    (send-err eyre-id 404 'no such export')
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:reg  bind:m  (read-settings 1)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  day=@t  (end [3 10] (en-iso:reg now))
  ?:  =(%'people.csv' which)
    =/  fname=@t  (rap 3 'register-people-' day '.csv' ~)
    =/  body=octs  (as-octs:mimes:html (csv-people:reg regs s))
    (send-download eyre-id 'text/csv; charset=utf-8' fname body)
  ?:  =(%'regs.csv' which)
    =/  fname=@t  (rap 3 'register-regs-' day '.csv' ~)
    =/  body=octs  (as-octs:mimes:html (csv-regs:reg regs s))
    (send-download eyre-id 'text/csv; charset=utf-8' fname body)
  ?:  =(%'intents.csv' which)
    ;<  ins=(list intent:reg)  bind:m  (load-intents 1)
    =/  fname=@t  (rap 3 'register-intentions-' day '.csv' ~)
    =/  body=octs  (as-octs:mimes:html (csv-intents:reg ins))
    (send-download eyre-id 'text/csv; charset=utf-8' fname body)
  ;<  b=bundle:reg  bind:m  (read-bundle 1)
  ?:  =(%'bundle.json' which)
    =/  fname=@t  (rap 3 'register-' day '.json' ~)
    =/  body=octs  (as-octs:mimes:html (en:json:html (en-bundle:reg b)))
    (send-download eyre-id 'application/json; charset=utf-8' fname body)
  =/  a=@  (jam-bundle:reg b)
  =/  fname=@t  (rap 3 'register-' day '.jam' ~)
  (send-download eyre-id 'application/octet-stream' fname [(met 3 a) a])
::  +serve-import: a jam or a JSON bundle, inspected with dry=1 and
::  applied otherwise. A bundle that does not read answers 400 saying
::  what was wrong with it, and nothing is written.
::
::  The dry run answers a confirm token over the decoded bundle and the
::  ids the tree holds right now. The apply needs that token back, so a
::  restore that was inspected against a different tree is refused.
::
++  serve-import
  |=  [eyre-id=@ta jon=json args=quay:eyre by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  dry=?  =('1' (fall (get-key:kv:html-utils 'dry' args) ''))
  =/  wipe=?  =('1' (fall (get-key:kv:html-utils 'wipe' args) ''))
  =/  b64=@t  (gs:reg jon 'jam')
  =/  got=(each bundle:reg @t)
    ?.  =('' b64)
      =/  dec=(unit (unit octs))  (mole |.((de:base64:mimes:html b64)))
      ?~  dec  [%| 'jam: not base64']
      ?~  u.dec  [%| 'jam: not base64']
      =/  cued=(unit bundle:reg)  (cue-bundle:reg q.u.u.dec)
      ?~  cued  [%| 'jam: not a register bundle']
      [%& u.cued]
    ?.  (has-key:reg jon 'bundle')  [%| 'jam or bundle is required']
    (de-bundle-why:reg (gj:reg jon 'bundle'))
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  b=bundle:reg  p.got
  ;<  have=(list reg:reg)  bind:m  (load-regs 1)
  =/  here=(set @ta)  (sy (turn have |=(r=reg:reg id.r)))
  =/  confirm=@t  (hex-of:reg (sham [b here]) 8)
  ?:  dry
    =/  ids=(list @ta)  (turn regs.b |=(r=reg:reg id.r))
    =/  stamps=(list @da)  (turn regs.b |=(r=reg:reg created.r))
    =/  over=@ud  (lent (skim ids |=(i=@ta (~(has in here) i))))
    =/  done=@ud  (lent (skim regs.b |=(r=reg:reg =(%complete status.r))))
    =/  wl=@ud  (lent (skim regs.b |=(r=reg:reg =(%waitlist status.r))))
    =/  gone=@ud  (lent (skim regs.b |=(r=reg:reg =(%cancelled status.r))))
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['regs' (en-num:reg (lent regs.b))]
        ['complete' (en-num:reg done)]
        ['waitlist' (en-num:reg wl)]
        ['cancelled' (en-num:reg gone)]
        ['earliest' (en-maybe-time:reg (min-date stamps))]
        ['latest' (en-maybe-time:reg (max-date stamps))]
        ['event_days' (gj:reg (gj:reg settings.b 'event') 'days')]
        ['overwrite' (en-num:reg over)]
        ::  null for a bundle from before the intentions: a restore of it
        ::  leaves the ship's own alone
        ['intents' ?~(intents.b ~ (en-num:reg (lent u.intents.b)))]
        ::  null for a bundle from before the signatures, which a
        ::  restore leaves alone
        ['sigs' ?~(sigs.b ~ (en-num:reg (lent u.sigs.b)))]
        ['confirm' s+confirm]
    ==
  =/  said=@t  (fall (get-key:kv:html-utils 'confirm' args) '')
  ?.  =(said confirm)
    (send-err eyre-id 400 'confirm: the dry run token is missing or stale')
  ;<  err=(unit tang)  bind:m
    (poke-soft:io (rf 1 / %'main.sig') [[/register %bundle] [wipe by b]])
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['ok' b+&] ['applied' (en-num:reg (lent regs.b))]])
::  +serve-add: a manual registration. Strict input, the duplicate rule
::  the pilgrims have, and no window or cap check at all.
::
++  serve-add
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-input:reg (gj:reg jon 'input') &)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  dup=(unit reg:reg)  (dup-of regs email.contact.p.got %$)
  ?^  dup
    %^  send-json  eyre-id  409
    (pairs:enjs:format ~[['error' s+'email: already registered'] ['code' s+'duplicate']])
  ;<  eny=@uvJ  bind:m  get-entropy:io
  =/  rid=@ta  (rid-from:reg eny)
  =/  token=@t  (token-from:reg eny)
  =/  paper=?  (gb:reg jon 'waiver_paper')
  =/  pj=json  (gj:reg jon 'paid')
  =/  meth=@t  (gs:reg pj 'method')
  =/  paid=?  &(?=([%o *] pj) ?=(?(%check %cash %other) meth))
  ?:  &(paid !paper)
    (send-err eyre-id 400 'paid: a payment needs the waiver on paper')
  =/  after=@tas  ?:(assistance.p.got %assistance %payment)
  =/  final=@tas  ?.(paper %waiver ?.(paid after %complete))
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'add']  ['rid' s+rid]  ['token' s+token]  ['by' s+by]
        ['input' (gj:reg jon 'input')]
        ['exempt' b+(gb:reg jon 'exempt')]
        ['waiver_paper' b+paper]
        ['paid' pj]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['rid' s+rid] ['token' s+token] ['status' s+final]])
::  ==  the check-in

::  +by-last: the roster's order, the first person's last name, ties
::  broken by rid. +aor and not +lth: a cord compares as a number, and
::  'ab' is the larger number but the earlier name.
::
++  by-last
  |=  [a=reg:reg b=reg:reg]
  ^-  ?
  =/  x=@t  ?~(people.a '' (lower last.i.people.a))
  =/  y=@t  ?~(people.b '' (lower last.i.people.b))
  ?.  =(x y)  (aor x y)
  (aor id.a id.b)
::  +find-by-id: one registration out of a list already loaded
::
++  find-by-id
  |=  [regs=(list reg:reg) rid=@ta]
  ^-  (unit reg:reg)
  ?:  =(%$ rid)  ~
  |-  ^-  (unit reg:reg)
  ?~  regs  ~
  ?:  =(rid id.i.regs)  `i.regs
  $(regs t.regs)
::  +serve-checkin-roster: every party a volunteer may meet that day,
::  sorted by the first person's last name. A draft is not a
::  registration yet and is left out; a cancelled one is carried, so a
::  volunteer searching the name reads the red answer rather than
::  nothing.
::
::  +serve-checkin-page: what a pilgrim's check-in link reads. The day
::  is the ship's clock where the event is, never the link's.
::
++  serve-checkin-page
  |=  [eyre-id=@ta rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ;<  now=@da  bind:m  get-time:io
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  s=settings:reg  (de-settings:reg sj)
  =/  days=(list @t)  (event-days:reg sj)
  =/  day=(unit @tas)  (event-day:reg days offset.s now)
  =/  over=?  (event-over:reg days offset.s now)
  =/  opens=@t  (next-event-day:reg days offset.s now)
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.u.cur)
  =/  ok=(list ?)  (signed-people:reg people.u.cur sigs (party-paper:reg u.cur))
  (send-json eyre-id 200 (en-checkin-page:reg u.cur day over opens ok))
::  +serve-self-checkin: the pilgrim checks in the people named by
::  index. Only adds, never undoes: taking a check-in back is the
::  volunteers' and the organizers' to do. A party that is not complete
::  is sent to the organizers; before the day, or after the last, the
::  page says so by the code.
::
++  serve-self-checkin
  |=  [eyre-id=@ta rid=@t tok=@t jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=(unit reg:reg)  bind:m  (with-reg eyre-id rid tok)
  ?~  cur  (send-err eyre-id 404 'no such registration')
  ;<  now=@da  bind:m  get-time:io
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  s=settings:reg  (de-settings:reg sj)
  =/  days=(list @t)  (event-days:reg sj)
  =/  day=(unit @tas)  (event-day:reg days offset.s now)
  =/  over=?  (event-over:reg days offset.s now)
  =/  opens=@t  (next-event-day:reg days offset.s now)
  =/  coded  |=([code=@ud why=@t tag=@t] (send-json eyre-id code (pairs:enjs:format ~[['error' s+why] ['code' s+tag]])))
  ?.  =(%complete status.u.cur)  (coded 409 'this registration is not complete' 'gone')
  ?:  over  (coded 409 'the event is over' 'over')
  ?~  day  (coded 409 'not today' 'early')
  =/  idx=(list (unit @ud))
    (turn (ga:reg jon 'people') |=(j=json ?:(?=([%n *] j) (rush p.j dem) ~)))
  =/  n=@ud  (lent people.u.cur)
  ?~  idx  (send-err eyre-id 400 'people: name who is here, by index')
  =/  bad=?  (lien `(list (unit @ud))`idx |=(i=(unit @ud) ?~(i & (gte u.i n))))
  ?:  bad  (send-err eyre-id 400 'people: name who is here, by index')
  ?:  (gth (lent idx) 20)  (send-err eyre-id 400 'people: too many')
  ::  a person with no signed waiver checks in like anyone else. The
  ::  page answered shows each name with its waiver, and the volunteers
  ::  at the start send the unsigned to the paper table (sneagan,
  ::  2026-11-30: signing is offered here, not required).
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.u.cur)
  =/  ok=(list ?)  (signed-people:reg people.u.cur sigs (party-paper:reg u.cur))
  =/  want=(list @ud)  (murn `(list (unit @ud))`idx |=(i=(unit @ud) i))
  =/  items=(list json)
    %+  turn  want
    |=  i=@ud
    (pairs:enjs:format ~[['rid' s+id.u.cur] ['i' (en-num:reg i)]])
  ::  the party is already in hand, so the batch is checked against it
  ::  alone rather than against a fresh read of the whole tree
  ;<  got=[done=@ud bad=(list json)]  bind:m
    (apply-checkins ~[u.cur] u.day 'pilgrim' items 0 ~)
  ;<  out=[done=@ud bad=(list json)]  bind:m
    (confirm-checkins u.day items got)
  ?^  bad.out  (send-err eyre-id 500 'the ship did not take the check-in')
  ::  the writer applies after this answer leaves, so the page is
  ::  painted from the same rule the writer runs, not from a read that
  ::  would race it
  =/  r=reg:reg
    |-  ^-  reg:reg
    ?~  want  u.cur
    =/  next=(unit reg:reg)  (with-checkin:reg u.cur i.want u.day 'pilgrim' now |)
    $(want t.want, u.cur ?~(next u.cur u.next))
  (send-json eyre-id 200 (en-checkin-page:reg r day over opens ok))
::  +serve-checkin-mail: the morning's links. Complete parties with
::  nobody checked in that day yet, and no line saying the link went
::  out, unless `again`. At most a hundred a press (twenty-five when live); the page presses
::  until none remain. Each recipient gets a ring note with the filled
::  subject and the history line the next press reads. A send that did
::  not go out gets no history line, so a repress retries it.
::
++  serve-checkin-mail
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  want=(unit @tas)  (checkin-day:reg (gs:reg jon 'day'))
  ?~  want  (send-err eyre-id 400 'day: fri, sat or sun')
  =/  again=?  (gb:reg jon 'again')
  =/  mark=@t  (cat 3 'email.checkin.' u.want)
  ;<  now=@da  bind:m  get-time:io
  ::  a resend pages by time: the first press of a resend starts it now,
  ::  answers that moment as `since`, and every later press sends it
  ::  back, so each press resends to the parties whose link went out
  ::  before the resend began and moves on. Without it a resend could
  ::  only ever reach the first press's parties.
  ::  never later than now: a `since` in the future would make every
  ::  party due on every press
  =/  since=@da
    =/  ms=(unit @ud)  (gn:reg jon 'since')
    ?~  ms  now
    =/  at=@da  (from-unix-ms:chrono:userlib u.ms)
    ?:((gth at now) now at)
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  =/  cj=json  (with-starter:reg raw-cj)
  =/  day-word=@t  ?+(u.want 'Friday' %sat 'Saturday', %sun 'Sunday')
  =/  due=(list reg:reg)
    %+  skim  (sort regs by-last)
    |=  r=reg:reg
    ?.  =(%complete status.r)  |
    ::  a family that walks only Sunday gets no Friday link
    ?.  (there-that-day:reg r u.want)  |
    ?:  (lien people.r |=(p=person:reg (~(has ^by checkins.p) u.want)))  |
    ?:  again  !(lien history.r |=(st=step:reg &(=(mark what.st) (gte at.st since))))
    !(lien history.r |=(st=step:reg =(mark what.st)))
  ::  live sends go out at most two a second: the mail service refuses
  ::  faster, and three refusals in a row end the press. A live press is
  ::  twenty-five: half a second's pause and the send itself each, so
  ::  about thirty seconds when a send takes a second, well inside the minute
  ::  nginx gives a request; an answer cut off there would leave the
  ::  sends running with no history lines yet, and a second press would
  ::  mail the same people again.
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  live=?  =(%live mode:(de-settings:reg sj))
  =/  pace=@dr  ?:(live ~s0..8000 ~s0)
  =/  batch=(list reg:reg)  (scag ?:(live 25 100) due)
  =/  left=@ud  (sub (lent due) (lent batch))
  ;<  sent=@ud  bind:m  (mail-each batch 'checkin' mark day-word by pace 0 0)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['sent' (en-num:reg sent)]
      ::  the ones this press tried and did not send: the mail service
      ::  refused them, or three refusals in a row ended the press. They
      ::  have no history line, so the next press tries them again.
      ['failed' (en-num:reg (sub (lent batch) (min sent (lent batch))))]
      ['remaining' (en-num:reg left)]
      ['since' (en-num:reg (unm:chrono:userlib since))]
  ==
::  +mail-each: one recipient at a time: the ring note that stands in
::  for the send, then the history line
::
++  mail-each
  |=  [batch=(list reg:reg) tpl=@t mark=@t day=@t by=@t pace=@dr sent=@ud bad=@ud]
  =/  m  (fiber:fiber:nexus ,@ud)
  ^-  form:m
  ?~  batch  (pure:m sent)
  ::  Three refusals in a row is the provider, not the recipients: an
  ::  unverified domain or a bad key refuses everyone, and a hundred
  ::  outbound calls that each wait out their deadline would hold this
  ::  request open for hours. Stop, and let the button be pressed again
  ::  once the setting is fixed; nothing here has been marked as sent.
  ?:  (gte bad 3)  (pure:m sent)
  =/  r=reg:reg  i.batch
  ;<  got=[ok=? subj=@t]  bind:m  (send-mail r tpl mark (mail-vars r 0 day) by)
  ;<  ~  bind:m  ?:(=(~s0 pace) (pure:(fiber:fiber:nexus ,~) ~) (sleep:io pace))
  ::  a send that did not go out gets no history line, so the next
  ::  press of the button picks it up again
  ?.  ok.got  (mail-each t.batch tpl mark day by pace sent +(bad))
  =/  line=json
    (pairs:enjs:format ~[['op' s+'mail-sent'] ['rid' s+id.r] ['what' s+mark] ['by' s+by]])
  ;<  err2=(unit tang)  bind:m  (poke-writer line)
  (mail-each t.batch tpl mark day by pace ?^(err2 sent +(sent)) 0)
++  serve-checkin-roster
  |=  [eyre-id=@ta day=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  want=(unit @tas)  (checkin-day:reg day)
  ?~  want  (send-err eyre-id 400 'day: fri, sat or sun')
  ;<  now=@da  bind:m  get-time:io
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  all=(map @ta json)  bind:m  (load-sigs 1)
  ;<  cj=json  bind:m  (read-json (rf 1 / %'counts.json'))
  =/  shown=(list reg:reg)  (skip regs |=(r=reg:reg =(%draft status.r)))
  =/  rows=(list reg:reg)  (sort shown by-last)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['day' s+u.want]
      ['now' (en-time:reg now)]
      ['rows' a+(turn rows |=(r=reg:reg (en-roster-row:reg r u.want (signed-of r all))))]
      ['planned' (planned:reg rows u.want)]
      ['expected' (en-num:reg (checkin-expected:reg rows u.want))]
      ['done' (en-num:reg (checkin-done:reg rows u.want))]
      ['counts' (gj:reg cj u.want)]
  ==
::  +serve-checkin: a batch of taps from one phone. Each item is checked
::  against the tree here, so a rid or an index that is gone comes back
::  named instead of vanishing into the writer.
::
++  serve-checkin
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  want=(unit @tas)  (checkin-day:reg (gs:reg jon 'day'))
  ?~  want  (send-err eyre-id 400 'day: fri, sat or sun')
  =/  items=(list json)  (ga:reg jon 'checkins')
  ?:  (gth (lent items) 200)  (send-err eyre-id 400 'checkins: over 200 in one batch')
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  got=[done=@ud bad=(list json)]  bind:m
    (apply-checkins regs u.want by items 0 ~)
  ;<  out=[done=@ud bad=(list json)]  bind:m
    (confirm-checkins u.want items got)
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['applied' (en-num:reg done.out)] ['rejected' a+bad.out]])
::  +apply-checkins: one writer op per good item, one named refusal per
::  bad one. The count is of items the writer took, not of tree changes:
::  a tap on someone already checked in is applied and changes nothing.
::
++  apply-checkins
  |=  [regs=(list reg:reg) day=@tas by=@t items=(list json) done=@ud bad=(list json)]
  =/  m  (fiber:fiber:nexus ,[@ud (list json)])
  ^-  form:m
  ?~  items  (pure:m [done (flop bad)])
  =/  it=json  i.items
  =/  rid=@t  (gs:reg it 'rid')
  ::  an item with no index, or one that is not a number, is a bad item
  ::  and is named as one. Reading it as person 0 would check in the
  ::  wrong pilgrim.
  =/  idx=(unit @ud)  (gn:reg it 'i')
  =/  i=@ud  (fall idx 0)
  =/  cur=(unit reg:reg)  (find-by-id regs ?:((ok-rid:reg rid) `@ta`rid %$))
  ::  the person the tap means: by its name when it carries one, so a
  ::  phone holding a roster from before an edit moved people still
  ::  checks in the one it showed (+person-at)
  =/  at=(unit @ud)
    ?~  cur  ~
    ?~  idx  ~
    (person-at:reg people.u.cur u.idx (gs:reg it 'first') (gs:reg it 'last') (fall (gn:reg it 'n') 0))
  =/  why=@t
    ?~  idx  'bad index'
    ?~  cur  'no such registration'
    ?~  at  'no such person'
    ''
  ?.  =('' why)
    =/  row=json
      (pairs:enjs:format ~[['rid' s+rid] ['i' (en-num:reg i)] ['why' s+why]])
    (apply-checkins regs day by t.items done [row bad])
  ::  a paper waiver the volunteer took goes in before the check-in, so
  ::  a queue drained later lands both in one order
  ;<  perr=(unit tang)  bind:m
    =/  n  (fiber:fiber:nexus ,(unit tang))
    ?.  &((gb:reg it 'paper') !(gb:reg it 'undo'))  (pure:n ~)
    =/  p=person:reg  (snag (need at) people:(need cur))
    =/  ps=sig:reg
      :*  first.p  last.p  child.p  %paper  (rap 3 ~[first.p ' ' last.p])  ''
          *@da  by  ''  ''  (pdf-hash:reg waiver-pdf)  ''
      ==
    (poke-writer (en-sign-op id:(need cur) ps))
  ?^  perr
    =/  row=json
      %-  pairs:enjs:format
      :~  ['rid' s+rid]  ['i' (en-num:reg i)]
          ['why' s+'the ship did not take this tap']
      ==
    (apply-checkins regs day by t.items done [row bad])
  =/  pk=json
    %-  pairs:enjs:format
    :~  ['op' s+'checkin']  ['rid' s+rid]  ['i' (en-num:reg (need at))]
        ['day' s+day]  ['undo' b+(gb:reg it 'undo')]  ['by' s+by]
        ['first' s+(gs:reg it 'first')]  ['last' s+(gs:reg it 'last')]
        ['n' (en-num:reg (fall (gn:reg it 'n') 0))]
    ==
  ;<  err=(unit tang)  bind:m  (poke-writer pk)
  ::  a writer that would not take the poke is neither applied nor
  ::  silently dropped: the phone hears it and taps again
  ?^  err
    =/  row=json
      %-  pairs:enjs:format
      :~  ['rid' s+rid]  ['i' (en-num:reg i)]
          ['why' s+'the ship did not take this tap']
      ==
    (apply-checkins regs day by t.items done [row bad])
  (apply-checkins regs day by t.items +(done) bad)
::  +confirm-checkins: what the batch said it applied, read back. A
::  writer poke is answered when the writer takes it, not when it has
::  applied it, and the writer can still refuse a tap the route took
::  (an edit removed the person in between). So a barrier goes to the
::  writer after the batch; the writer takes one poke at a time, and its
::  taking the barrier means every tap above has landed or been refused.
::  Each check-in the route took is then read back from its registration,
::  and one that did not land is answered as not taken, so the phone keeps
::  it and sends it again, and a resend for someone who left is refused
::  by name where the volunteer sees it.
::
++  confirm-checkins
  |=  [day=@tas items=(list json) got=[done=@ud bad=(list json)]]
  =/  m  (fiber:fiber:nexus ,[@ud (list json)])
  ^-  form:m
  ;<  *  bind:m  (poke-writer (pairs:enjs:format ~[['op' s+'barrier']]))
  =/  refused=(set [@t @ud])
    %-  silt
    %+  turn  bad.got
    |=(j=json [(gs:reg j 'rid') (fall (gn:reg j 'i') 0)])
  (confirm-each day items refused done.got bad.got)
++  confirm-each
  |=  [day=@tas items=(list json) refused=(set [@t @ud]) done=@ud bad=(list json)]
  =/  m  (fiber:fiber:nexus ,[@ud (list json)])
  ^-  form:m
  ?~  items  (pure:m [done bad])
  =/  it=json  i.items
  =/  rid=@t  (gs:reg it 'rid')
  =/  idx=(unit @ud)  (gn:reg it 'i')
  ?~  idx  (confirm-each day t.items refused done bad)
  ?:  (~(has in refused) [rid u.idx])  (confirm-each day t.items refused done bad)
  ::  only check-ins are read back. An undo the writer refused is for
  ::  someone no longer in the party, and reading undos back as well
  ::  could set two phones resending a tap and an undo at each other
  ?:  (gb:reg it 'undo')  (confirm-each day t.items refused done bad)
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 ?:((ok-rid:reg rid) `@ta`rid %$))
  ;<  sigs=(list sig:reg)  bind:m
    ?~  cur  (pure:(fiber:fiber:nexus ,(list sig:reg)) ~)
    ?.  (gb:reg it 'paper')  (pure:(fiber:fiber:nexus ,(list sig:reg)) ~)
    (read-sigs 1 id.u.cur)
  =/  landed=?
    ?~  cur  |
    =/  at=(unit @ud)
      (person-at:reg people.u.cur u.idx (gs:reg it 'first') (gs:reg it 'last') (fall (gn:reg it 'n') 0))
    ?~  at  |
    ?&  (~(has by checkins:(snag u.at people.u.cur)) day)
        ?|  !(gb:reg it 'paper')
            (snag u.at (signed-people:reg people.u.cur sigs (party-paper:reg u.cur)))
        ==
    ==
  ?:  landed  (confirm-each day t.items refused done bad)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['rid' s+rid]  ['i' (en-num:reg u.idx)]
        ['why' s+'the ship did not take this tap']
    ==
  (confirm-each day t.items refused ?:(=(0 done) 0 (dec done)) [row bad])
::  +do-checkin: one person checked in, or the check-in taken back. A
::  tap that changes nothing writes nothing: no grub, no ring entry, no
::  beacon, so two volunteers tapping the same name cost one write.
::
++  do-checkin
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  =/  by=@t  (by-of jon)
  =/  i=@ud  (fall (gn:reg jon 'i') 0)
  =/  undo=?  (gb:reg jon 'undo')
  =/  want=(unit @tas)  (checkin-day:reg (gs:reg jon 'day'))
  ?~  want  (refuse 'checkin' 'day: fri, sat or sun')
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'checkin' 'no such registration')
  ::  the person again, against the record as the writer holds it: an
  ::  edit may have moved people since the route resolved the tap
  =/  at=(unit @ud)
    (person-at:reg people.u.cur i (gs:reg jon 'first') (gs:reg jon 'last') (fall (gn:reg jon 'n') 0))
  ?~  at  (refuse 'checkin' 'no such person')
  =/  next=(unit reg:reg)  (with-checkin:reg u.cur u.at u.want by now undo)
  ?~  next  (refuse 'checkin' 'no such person')
  ?:  =(u.next u.cur)  (pure:m |)
  ;<  ~  bind:m  (write-reg 0 u.next |)
  ;<  ~  bind:m  (note-rid 'checkin' & u.want by rid)
  (pure:m &)
::  ==  signatures
::  docs/superpowers/plans/2026-11-30-register-waiver-signatures.md
::
::  +read-sigs: a party's records; none when there is no file yet
::
++  read-sigs
  |=  [up=@ud rid=@ta]
  =/  m  (fiber:fiber:nexus ,(list sig:reg))
  ^-  form:m
  ;<  j=json  bind:m  (read-json (rf up /sigs rid))
  (pure:m (de-sigs:reg j))
::  +load-sigs: every party's records as stored, by rid
::
::  ponytail: one read of the whole /sigs dir per roster load. If the
::  roster slows by a fifth on the production copy, keep an index.
::
++  load-sigs
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(map @ta json))
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv up /sigs) ~)
  ?.  ?=([%ball *] vw)  (pure:m ~)
  ?~  fil.ball.vw  (pure:m ~)
  %-  pure:m
  %-  malt
  %+  murn  ~(tap by contents.u.fil.ball.vw)
  |=  [nam=@ta c=[=sang:tarball gain=? bang=(unit tang)]]
  ^-  (unit [@ta json])
  =/  j=(unit json)  (mole |.(!<(json (need-vase:tarball sang.c))))
  ?~(j ~ `[nam u.j])
++  signed-of
  |=  [r=reg:reg all=(map @ta json)]
  ^-  (list ?)
  (signed-people:reg people.r (de-sigs:reg (~(gut by all) id.r ~)) (party-paper:reg r))
::  +put-sigs: a party's records, fresh with retention on, or over the
::  ones there
::
++  put-sigs
  |=  [up=@ud rid=@ta j=json fresh=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  road=road:tarball  (rf up /sigs rid)
  ?.  fresh  (over:io road [[/ %json] j])
  ;<  *  bind:m  (make-gained-soft:io road |+[[[/ %json] j] ~])
  (pure:m ~)
::  +restore-sigs: each party's records from a bundle
::
++  restore-sigs
  |=  [wipe=? had=(map @ta json) l=(list [@ta json])]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  l  (pure:m ~)
  =/  [rid=@ta new=json]  i.l
  =/  old=(unit json)  (~(get by had) rid)
  =/  keep=(list json)  ?.(&(?=(^ old) ?=([%a *] u.old)) ~ p.u.old)
  =/  more=(list json)  ?.(?=([%a *] new) ~ p.new)
  =/  both=json
    ?:  wipe  new
    a+(weld keep (skip more |=(x=json (lien keep |=(y=json =(x y))))))
  ;<  ~  bind:m  (put-sigs 0 rid both ?=(~ old))
  (restore-sigs wipe had t.l)
++  put-keys
  |=  [j=json kv=(list [@t json])]
  ^-  json
  ?.  ?=([%o *] j)  j
  [%o (~(gas by p.j) kv)]
::  +sign-link: the link that opens only the signing page
::
++  sign-link
  |=  [site=@t r=reg:reg]
  ^-  @t
  (rap 3 ~[site '/apps/register/#sign/' id.r '/' (sign-token:reg token.r)])
::  +missing-names: who is still to sign, for a template
::
++  missing-names
  |=  [r=reg:reg sigs=(list sig:reg)]
  ^-  @t
  =/  ok=(list ?)  (signed-people:reg people.r sigs (party-paper:reg r))
  =/  names=(list @t)
    =/  ps=(list person:reg)  people.r
    |-  ^-  (list @t)
    ?~  ps  ~
    =/  rest  $(ps t.ps, ok ?~(ok ~ t.ok))
    ?:  ?~(ok | i.ok)  rest
    [(rap 3 ~[first.i.ps ' ' last.i.ps]) rest]
  ?~  names  ''
  (rap 3 [i.names (turn t.names |=(t=@t (cat 3 ', ' t)))])
::  +en-sign-op: the writer's poke for one record
::
++  en-sign-op
  |=  [rid=@ta s=sig:reg]
  ^-  json
  (put-keys (en-sig:reg s) ~[['op' s+'sign'] ['rid' s+rid]])
::  +with-signer: the registration the signing page names, opened by
::  its manage token or its sign token. Answers which: only the manage
::  token is shown the sign link, so a forwarded link stays a signing
::  link. A party with no token is never opened, since the sign token
::  of '' would be anyone's.
::
++  with-signer
  |=  [rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,(unit [r=reg:reg manage=?]))
  ^-  form:m
  ?.  (ok-rid:reg rid)  (pure:m ~)
  ?:  =('' tok)  (pure:m ~)
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 1 `@ta`rid)
  ?~  cur  (pure:m ~)
  ?:  =('' token.u.cur)  (pure:m ~)
  ?:  =(tok token.u.cur)  (pure:m `[u.cur &])
  ?:  =(tok (sign-token:reg token.u.cur))  (pure:m `[u.cur |])
  (pure:m ~)
::  +serve-waivers: the signing page's party
::
++  serve-waivers
  |=  [eyre-id=@ta rid=@t tok=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  got=(unit [r=reg:reg manage=?])  bind:m  (with-signer rid tok)
  ?~  got  (send-err eyre-id 404 'no such registration')
  =/  r=reg:reg  r.u.got
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.r)
  ;<  now=@da  bind:m  get-time:io
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  s=settings:reg  (de-settings:reg sj)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['status' s+status.r]
      ['doc' s+(pdf-hash:reg waiver-pdf)]
      ::  the day the signature is dated, where the event is
      ['date' s+(local-date:reg offset.s now)]
      ['people' (en-sign-people:reg r sigs)]
      ['link' ?.(manage.u.got ~ s+(sign-link (site-url sj) r))]
  ==
::  +serve-sign-person: one person's signature from the signing page.
::  The page names the person, the role, the signer and the mark. The
::  ship names the child flag, the consent sentence it shows, the time
::  and where it came from. A self signer is the person's own name.
::
++  serve-sign-person
  |=  [eyre-id=@ta rid=@t tok=@t jon=json ip=@t ua=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  coded  |=([code=@ud why=@t tag=@t] (send-json eyre-id code (pairs:enjs:format ~[['error' s+why] ['code' s+tag]])))
  ;<  got=(unit [r=reg:reg manage=?])  bind:m  (with-signer rid tok)
  ?~  got  (send-err eyre-id 404 'no such registration')
  =/  r=reg:reg  r.u.got
  ?:  ?=(?(%cancelled %draft) status.r)  (coded 409 'this registration is not active' 'gone')
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.r)
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  =/  first=@t  (gs:reg jon 'first')
  =/  last=@t  (gs:reg jon 'last')
  =/  who=(list person:reg)  (skim people.r |=(p=person:reg (name-is:reg p first last)))
  ?~  who  (coded 404 'no such person in this party' 'person')
  =/  role=@t  (gs:reg jon 'role')
  ::  paper is a volunteer's, never the page's
  =/  rt=@tas  ?:(?=(?(%self %guardian) role) role %$)
  ::  a father and son can share a name: pick the adult for self and
  ::  the child for guardian
  =/  fit=(list person:reg)
    ?:  =(%self rt)  (skim `(list person:reg)`who |=(p=person:reg !child.p))
    ?:  =(%guardian rt)  (skim `(list person:reg)`who |=(p=person:reg child.p))
    ~
  =/  target=person:reg  ?~(fit i.who i.fit)
  =/  s=sig:reg
    :*  first.target  last.target  child.target  rt
        ?:  =(%self rt)  (trim-space:reg (end [3 200] (rap 3 ~[first.target ' ' last.target])))
        (trim-space:reg (end [3 200] (gs:reg jon 'signer')))
        (gs:reg jon 'mark')  *@da  'pilgrim'  ip  ua  (gs:reg jon 'doc')
        ?.  (gb:reg jon 'consent')  ''
        (gs:reg (with-starter:reg raw-cj) 'sign.consent')
    ==
  =/  why  (sign-why:reg r sigs s (pdf-hash:reg waiver-pdf))
  ?^  why  (coded code.u.why why.u.why tag.u.why)
  ;<  err=(unit tang)  bind:m  (poke-writer (en-sign-op id.r s))
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ::  read back after a barrier: the writer checks again, and a second
  ::  guardian signing on another phone at the same moment may have won
  ;<  *  bind:m  (poke-writer (pairs:enjs:format ~[['op' s+'barrier']]))
  ;<  after=(list sig:reg)  bind:m  (read-sigs 1 id.r)
  ?.  (lien after |=(x=sig:reg =(x s(at at.x))))
    (coded 409 'the ship did not take the signature: reload the page' 'lost')
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['ok' b+&] ['people' (en-sign-people:reg r after)]])
::  +do-sign: one record appended to the party's /sigs/<rid>. The route
::  checked it, and the writer checks again against the tree as it is.
::
++  do-sign
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  rid=@ta  (rid-of jon)
  ;<  now=@da  bind:m  get-time:io
  ;<  cur=(unit reg:reg)  bind:m  (find-reg 0 rid)
  ?~  cur  (refuse 'sign' 'no such registration')
  ;<  sj=json  bind:m  (read-json (rf 0 /sigs rid))
  =/  have=(list json)  ?:(?=([%a *] sj) p.sj ~)
  =/  s=sig:reg
    :*  (gs:reg jon 'first')  (gs:reg jon 'last')  (gb:reg jon 'child')
        `@tas`(gs:reg jon 'role')  (trim-space:reg (end [3 200] (gs:reg jon 'signer')))
        (gs:reg jon 'mark')  now  (by-of jon)  (end [3 200] (gs:reg jon 'ip'))
        (end [3 400] (gs:reg jon 'ua'))  (gs:reg jon 'doc')  (gs:reg jon 'consent')
    ==
  =/  why  (sign-why:reg u.cur (de-sigs:reg sj) s (pdf-hash:reg waiver-pdf))
  ?^  why  (refuse 'sign' why.u.why)
  ;<  ~  bind:m  (put-sigs 0 rid a+(snoc have (en-sig:reg s)) !?=([%a *] sj))
  ;<  ~  bind:m  (note-rid 'sign' & (rap 3 ~[role.s ': ' first.s ' ' last.s]) by.s rid)
  (pure:m &)
::  +serve-sign-mail: the signing links. Complete parties with someone
::  still to sign and no line saying the link went out. Twenty-five a
::  press when live, a hundred in stub mode, paced and stopped as the
::  morning links are (+serve-checkin-mail); the page presses until
::  none remain. With dry, only how many are due.
::
++  serve-sign-mail
  |=  [eyre-id=@ta jon=json by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  mark=@t  'email.sign'
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  all=(map @ta json)  bind:m  (load-sigs 1)
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  due=(list reg:reg)
    %+  skim  (sort regs by-last)
    |=  r=reg:reg
    ?&  =(%complete status.r)
        !(levy (signed-of r all) |=(o=? o))
        !(lien history.r |=(st=step:reg =(mark what.st)))
    ==
  ?:  (gb:reg jon 'dry')
    (send-json eyre-id 200 (pairs:enjs:format ~[['due' (en-num:reg (lent due))]]))
  =/  live=?  =(%live mode:(de-settings:reg sj))
  =/  pace=@dr  ?:(live ~s0..8000 ~s0)
  =/  batch=(list reg:reg)  (scag ?:(live 25 100) due)
  ;<  sent=@ud  bind:m  (mail-each batch 'sign' mark '' by pace 0 0)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['sent' (en-num:reg sent)]
      ['failed' (en-num:reg (sub (lent batch) (min sent (lent batch))))]
      ['remaining' (en-num:reg (sub (lent due) (lent batch)))]
  ==
::  +serve-resend-template: one template, by hand, to one registration.
::  The subject is filled and noted in the ring, so a rehearsal reads
::  what would go out. Never a body: a body carries the manage link.
::
++  serve-resend-template
  |=  [eyre-id=@ta r=reg:reg jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  tpl=@t  (gs:reg jon 'template')
  ::  the names carry underscores, which a term may not, so they are
  ::  compared as cords
  =/  known=?
    ?|  =('confirmation' tpl)  =('manage' tpl)  =('promoted' tpl)
        =('assistance_approved' tpl)  =('assistance_declined' tpl)
        =('reminder' tpl)  =('cancelled' tpl)  =('checkin' tpl)
        =('sign' tpl)
        ::  the wait-list email goes out by itself on a wait-listed
        ::  submit, which left it the one template an organizer could
        ::  rewrite and never once see
        =('waitlist' tpl)
    ==
  ?.  known
    (send-err eyre-id 400 'template: not one this ship sends')
  ::  and that it would be true of this registration
  =/  untrue=(unit @t)  (tpl-ok:reg tpl r)
  ?^  untrue  (send-err eyre-id 409 u.untrue)
  ::  a signing link with nobody left to sign would name nobody
  ;<  sigs=(list sig:reg)  bind:m  (read-sigs 1 id.r)
  ?:  &(=('sign' tpl) =('' (missing-names r sigs)))
    (send-err eyre-id 409 'sign: everyone in the party has signed')
  ;<  raw-cj=json  bind:m  (read-json (rf 1 / %'copy.json'))
  ;<  regs=(list reg:reg)  bind:m  (load-regs 1)
  ;<  now=@da  bind:m  get-time:io
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  s=settings:reg  (de-settings:reg sj)
  ::  the check-in link names its day and goes out on that day: a hand
  ::  resend from the record is the fallback for "we never got it"
  =/  today=(unit @tas)  (event-day:reg (event-days:reg sj) offset.s now)
  ?:  &(=('checkin' tpl) ?=(~ today))
    (send-err eyre-id 409 'the check-in link is sent on the day')
  =/  day-word=@t  ?~(today '' ?+(u.today 'Friday' %sat 'Saturday', %sun 'Sunday'))
  =/  mark=@t  ?:(=('checkin' tpl) (cat 3 'email.checkin.' (need today)) (rap 3 'email.' tpl ~))
  =/  cj=json  (with-starter:reg raw-cj)
  =/  vars=(list [@t @t])  (mail-vars r (position-of:reg regs r) day-word)
  ;<  got=[ok=? subj=@t]  bind:m  (send-mail r tpl mark vars 'admin')
  ?.  ok.got  (send-err eyre-id 502 'the mail did not go out; try again in a minute')
  ::  a check-in link sent by hand counts as sent, so the morning press
  ::  does not send it again
  ;<  err2=(unit tang)  bind:m
    ::  and a signing link sent by hand counts as sent, so the press
    ::  that sends them all does not send this party a second
    ?.  |(=('checkin' tpl) =('sign' tpl))  (pure:(fiber:fiber:nexus ,(unit tang)) ~)
    (poke-writer (pairs:enjs:format ~[['op' s+'mail-sent'] ['rid' s+id.r] ['what' s+mark] ['by' s+'admin']]))
  ?^  err2  (send-err eyre-id 500 'the writer refused the poke')
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['ok' b+&] ['template' s+tpl] ['subject' s+subj.got]])
--
