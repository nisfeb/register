::  register: the model, pure. See docs/superpowers/specs/2026-09-17-register-design.md.
::
::    Import-free on purpose: the same file builds in the clay desk's
::    /lib, where -test reaches it, and in the app's code namespace,
::    where the nexus wraps it. Nothing here touches a ship: no bowl,
::    no roads, no vases.
::
|%
::  ==  the shapes
::
+$  days     [fri=? sat=? sun=?]
+$  checkin  [at=@da by=@t]
+$  person
  $:  first=@t
      last=@t
      child=?
      =days
      sun-ten=?                                 ::  full track sunday: 10 miles, else 2.5
      social-fri=?
      social-sat=?
      mass-fri=?
      mass-sat=?
      mass-sun=?
      holy-hour=?
      bus=?                                     ::  the motorcoach, every day
      trolley=?                                 ::  the Sunday trolley, a separate ride
      first-bsc=?
      knight-dame=?
      volunteer=?
      checkins=(map @tas checkin)               ::  %fri %sat %sun
  ==
+$  contact  [email=@t phone=@t street=@t city=@t state=@t zip=@t]
+$  payment
  $:  method=@tas                               ::  %none %stripe %check %cash %assistance %stub %other
      amount=@ud                                ::  cents, the fees
      gift=@ud                                  ::  cents, above the fees
      at=(unit @da)
      ref=@t                                    ::  the stripe session, a check number
      refunded=?
      note=@t
  ==
+$  waiver
  $:  method=@tas                               ::  %none %adopt %paper %stub
      envelope=@t
      status=@tas                               ::  %none %sent %completed %declined
      at=(unit @da)
  ==
+$  step   [at=@da by=@t what=@t]
::  what a form carries: everything a pilgrim may set
+$  input  [track=@tas =contact org=@t why=@t assistance=? together=? people=(list person)]
+$  reg
  $:  id=@ta
      status=@tas                               ::  see +transition-ok
      track=@tas                                ::  %full %bambino
      source=@tas                               ::  %web %admin
      created=@da
      updated=@da
      =contact
      org=@t
      why=@t
      assistance=?
      together=?
      people=(list person)
      =payment
      =waiver
      token=@t
      position=@ud                              ::  on the wait list, else 0
      notes=@t
      history=(list step)
      exempt=?                                  ::  an organizer's mark: outside the track caps
      prior=@tas                                ::  the status a cancel left, for reinstate
  ==
::  +$person-2: the person before Mass on Saturday and Sunday and the
::  trolley. Both older registration shapes hold these, so the reader
::  keeps the type rather than clamming old grubs against the new one.
::
+$  person-2
  $:  first=@t
      last=@t
      child=?
      =days
      sun-ten=?
      social-fri=?
      social-sat=?
      mass-fri=?
      holy-hour=?
      bus=?
      first-bsc=?
      knight-dame=?
      volunteer=?
      checkins=(map @tas checkin)
  ==
::  +$reg-2: the shape before the person grew. +read-reg lifts it.
::
+$  reg-2
  $:  id=@ta
      status=@tas
      track=@tas
      source=@tas
      created=@da
      updated=@da
      =contact
      org=@t
      why=@t
      assistance=?
      together=?
      people=(list person-2)
      =payment
      =waiver
      token=@t
      position=@ud
      notes=@t
      history=(list step)
      exempt=?
      prior=@tas
  ==
::  +$reg-1: the shape before exempt and prior. +read-reg lifts it.
::
+$  reg-1
  $:  id=@ta
      status=@tas
      track=@tas
      source=@tas
      created=@da
      updated=@da
      =contact
      org=@t
      why=@t
      assistance=?
      together=?
      people=(list person-2)
      =payment
      =waiver
      token=@t
      position=@ud
      notes=@t
      history=(list step)
  ==
::  what the grub holds: a version head, so a later shape is told apart
::  by the reader instead of clamming by luck
::
+$  stored-reg    [%3 =reg]
+$  stored-reg-2  [%2 old=reg-2]
+$  stored-reg-1  [%1 old=reg-1]
::  +$intent: one pilgrim in spirit, at /intents/<id>. Somebody who is
::  not walking leaves an intention: something they ask the walkers to
::  pray for, or something they will pray for themselves while the
::  walk is on. The organizers tag them, and hide the ones that should
::  not be read out (a spam flag is the same thing with a reason).
::
+$  intent
  $:  id=@ta
      created=@da
      updated=@da
      email=@t
      text=@t
      tags=(list @t)
      flag=@tas                                 ::  %none %hidden %spam
      notes=@t                                  ::  the organizers' own
  ==
+$  stored-intent  [%1 =intent]
::  +$bundle: a whole backup. Every registration entire, with its token,
::  the three documents as they stand, and the intentions.
::
::  intents is a unit on purpose. A %1 bundle, made before there were
::  intentions, reads as ~, and a restore of ~ leaves the intentions on
::  the ship alone: restoring an old backup must not take away what has
::  arrived since. [~ ~] is a bundle that really holds none.
::
::  sigs is a unit for the same reason: a bundle from before the
::  signatures leaves the ship's /sigs alone. Each entry is a party's
::  /sigs/<rid> document as it stands, carried whole.
::
+$  bundle    [%3 regs=(list reg) settings=json copy=json counts=json intents=(unit (list intent)) sigs=(unit (list [@ta json]))]
+$  bundle-2  [%2 regs=(list reg) settings=json copy=json counts=json intents=(unit (list intent))]
+$  bundle-1  [%1 regs=(list reg) settings=json copy=json counts=json]
::  +$sig: one signature, a record in the party's /sigs/<rid>, a JSON
::  array the writer only ever appends to. It names the person as the
::  party named them when they signed, so a rename detaches it.
::  docs/superpowers/plans/2026-11-30-register-waiver-signatures.md
::
+$  sig
  $:  first=@t
      last=@t
      child=?
      role=@tas                                 ::  %self %guardian %paper
      signer=@t                                 ::  the printed name
      mark=@t                                   ::  an SVG path, 600 by 150
      at=@da
      by=@t
      ip=@t
      ua=@t
      doc=@t                                    ::  sha-256 of the PDF shown
      consent=@t                                ::  the sentence ticked
  ==
::  the settings the code reads. Everything else in settings.json (the
::  organizations, the provider credentials) stays JSON.
::
+$  settings
  $:  fees=[full=@ud bambino=@ud suggested=@ud]
      caps=[full=@ud bambino=@ud social-fri=@ud social-sat=@ud late=@ud]
      hold=@dr
      open=(unit @da)
      close=(unit @da)
      cutoff=(unit @da)
      mode=@tas                                 ::  %live or %stub
      offset=@sd                                ::  hours from UTC: -5 is Eastern in December
      owed=(map @ta @ud)                        ::  an organizer's own fee for one party, by rid
      at-capacity=[full=? bambino=?]            ::  a track the organizers have called full
  ==
+$  counts  [full=@ud bambino=@ud social-fri=@ud social-sat=@ud late=@ud waitlist=@ud]
::  ==  caps, the spec's
::
++  max-email    200
++  max-phone    40
++  max-street   200
++  max-city     100
++  max-state    40
++  max-zip      20
++  max-org      120
++  max-why      2.000
++  max-name     80
++  max-notes    2.000
++  max-by       64
++  max-party    12
++  max-history  200
::  the history line a promotion off the wait list writes. The roster
::  row reads it back, so the two must be the same cord.
::
++  promote-what  'promoted from the wait list'
++  max-log      2.000
++  max-copy     4.000
++  max-waiver   20.000
++  max-intent   4.000                          ::  one intention, in bytes
++  max-intents  20.000                         ::  how many the ship will hold
++  max-tag      40
++  max-tags     12
::  +copy-cap: how long one copy string may be. The waiver is the terms
::  themselves, so it gets room; everything else is a line or a short
::  paragraph a pilgrim reads on a page.
::
++  copy-cap
  |=  key=@t
  ^-  @ud
  ?:(=('waiver.text' key) max-waiver max-copy)
::  ==  time
::
::  +de-iso: "2026-09-16T22:05:00Z" (a fraction is allowed and dropped,
::  Z only) to a @da, or ~. A day the month does not have is refused.
::
++  de-iso
  |=  t=@t
  ^-  (unit @da)
  =/  two   (bass 10 (stun [2 2] dit))
  =/  four  (bass 10 (stun [4 4] dit))
  =/  rule
    ;~  plug
      four
      ;~(pfix hep two)
      ;~(pfix hep two)
      ;~(pfix (just 'T') two)
      ;~(pfix col two)
      ;~(pfix col two)
      (punt ;~(pfix dot (plus dit)))
      (cold ~ (just 'Z'))
    ==
  =/  got  (rush t rule)
  ?~  got  ~
  =/  [y=@ud mo=@ud d=@ud h=@ud mi=@ud s=@ud *]  u.got
  ?.  ?&  (gte mo 1)   (lte mo 12)
          (gte d 1)    (lte d 31)
          (lth h 24)   (lth mi 60)  (lth s 60)
      ==
    ~
  =/  when=@da  (year [[& y] mo d h mi s ~])
  ?.  =((end [3 10] (en-iso when)) (end [3 10] t))  ~
  `when
::  +hash-text: the fingerprint of a string, for a record that must say
::  WHICH words somebody agreed to. The waiver's text is a copy value an
::  organizer may edit; the adoption stores this, so a later reader can
::  tell whether the terms have moved since.
::
::  +nl: one newline. A Hoon cord literal cannot hold an escape for it,
::  so any stored text with paragraphs is built rather than typed.
::
++  nl  `@t`10
::  +starter-waiver: the terms a fresh ship starts with. They are a
::  placeholder with the right shape, not legal advice: the organizers
::  paste their own wording over them with Edit text, and the adoption
::  records the fingerprint of whatever text was actually shown.
::
++  starter-waiver
  ::  The Order of Malta's own Release, Waiver, Indemnification and
  ::  Assumption of Risk Agreement for the Baby Steps Camino, transcribed
  ::  from CaminoWaiver2025.pdf word for word, including its own spelling.
  ::  The paper form's blank signature lines are not here: the pilgrim
  ::  signs by reading to the end, ticking the box and pressing Adopt and
  ::  sign, and the ship records the fingerprint of the exact wording they
  ::  were shown.
  ::
  ::  The organizers own this text like every other string: it is edited
  ::  on the page, under Edit text, The agreement. What is here is only
  ::  what a ship starts with.
  ::
  ^-  json
  :-  %s
  %+  rap  3
  :~
      'I acknowledge and affirm that my participation in this Event is'
      ' completely voluntary on my part, and that I am in no way relying'
      ' on the Hosts as defined below for any direction, training,'
      ' support, food, shelter, clothing, medical care, transportation or'
      ' any support of any kind. I undertake this Event on my own in a'
      ' show of support for the Event and the Hosts, and I am in no way'
      ' joined to or a part of the Hosts\' groups, or any of them. I am'
      ' not under the supervision or direction of the Hosts, or any of'
      ' them. By my participation I merely elect to walk the same route on'
      ' the same days as the Hosts, in no way relying on the Hosts in any'
      ' way, shape, manner of form.'
      nl  nl
      '1. In recognition of the risk of personal injury and/or property'
      ' damage while participating in the Baby Steps Camino Pilgrimage'
      ' (the "Event"), and as consideration for the right to participate'
      ' in the Event, I hereby for myself, my heirs, executors,'
      ' administrators, assigns, or personal representatives knowingly and'
      ' voluntarily enter into this Waiver and Release of Liability and'
      ' Indemnification Agreement (the "Agreement") and hereby waive any'
      ' and all rights, claims or causes of action of any kind whatsoever'
      ' arising out of my participation in the Event, and do hereby'
      ' release and forever discharge the Sovereign Military Hospitaller'
      ' Order of St. John of Jerusalem, of Rhodes, and of Malta (Order),'
      ' and the Sovereign Military Hospitaller Order of St. John of'
      ' Jerusalem, of Rhodes, and of Malta, American Association, USA, and'
      ' all their affiliates, managers, directors, members of Board of'
      ' Directors, officers, members, Hospitallers, Area Chairs, agents,'
      ' attorneys, employees, volunteers, heirs (born and unborn),'
      ' representatives, predecessors, successors and assigns, the Diocese'
      ' of St. Augustine, and its agents, attorneys, directors, officers,'
      ' employees, volunteers, heirs, representatives, predecessors,'
      ' successors and assigns and all sponsors and/or beneficiaries of'
      ' the Event (collectively, the "Hosts") from any and all liability,'
      ' claims, demands, damages, actions, or causes of action now'
      ' existing or which hereinafter may arise as a result of my'
      ' participation in the Event, whether foreseen or unforeseen,'
      ' whether any injury or damage is caused solely or partially by the'
      ' negligence of the Hosts, the negligence of myself or third'
      ' parties, the conditions of the course or any other cause'
      ' whatsoever, including without limitation active, passive, or gross'
      ' negligence. I expressly voluntarily assume any and all risk,'
      ' including injury to my person and property which may be caused as'
      ' a result of my participation in the Event, whether any injury or'
      ' damage is caused solely or partially by the negligence of the'
      ' Hosts, the negligence of myself or third parties, the conditions'
      ' of the course or any other cause whatsoever, including without'
      ' limitation active, passive, or gross negligence by any party.'
      nl  nl
      '2. I agree to indemnify, defend and hold harmless the Hosts'
      ' against any and all claims, suits or actions of any kind'
      ' whatsoever for liability, damages, loss, compensation or otherwise'
      ' brought by me or anyone on my behalf, including costs and'
      ' attorneys fees, on account of claims made by me or by anyone on my'
      ' behalf, whether foreseen or unforeseen, whether any injury or'
      ' damage is caused solely or partially by the negligence of the'
      ' Hosts, the negligence of myself or third parties, the conditions'
      ' of the course or any other cause whatsoever, including without'
      ' limitation active, passive, or gross negligence by any party.'
      nl  nl
      '3. I attest that I am physically fit and have trained sufficiently'
      ' for the Event, and that a licensed medical doctor has recently'
      ' verified my physical condition. I will not knowingly push myself'
      ' beyond my physical limits at any time during the Event. No Host is'
      ' responsible for first aid or other medical treatment of any kind'
      ' for me, including without limitation emergency medical treatment.'
      nl  nl
      '4. I recognize that various photographs, video recordings, and'
      ' other media may be taken during the Event. I hereby grant the'
      ' Hosts full permission to use any photographs, video recordings, or'
      ' other media of the Event that contain my likeness for the purpose'
      ' of promoting the Hosts, or any of them, and/or the Event, or for'
      ' any purpose deemed appropriate by the Hosts.'
      nl  nl
      '5. For safety purposes, I agree to refrain from using headphones'
      ' and/or cellular phones at any time that I am walking outside a'
      ' designated pedestrian lane, sidewalk, trail, path or beach during'
      ' the Event. I will be responsible for my physical condition,'
      ' remaining adequately nourished and hydrated, and for all necessary'
      ' precautions concerning exposure to sun, wildlife, surf, weather'
      ' and the elements in general.'
      nl  nl
      '6. I acknowledge that this Agreement is the entire agreement'
      ' between the Hosts and me, and that this Agreement cannot be'
      ' modified or changed in any way by representations or statements of'
      ' the Hosts or by me.'
      nl  nl
      '7. I hereby declare that I have read and fully understand this'
      ' Agreement in its entirety and that I am competent to sign this'
      ' Agreement. If I am signing on behalf of a minor, I represent that'
      ' I have full legal authority to sign on behalf of such minor. By'
      ' signing below, I agree to be bound by all of the terms and'
      ' conditions contained in this Agreement.'
  ==
++  hash-text
  |=  t=@t
  ^-  @t
  (scot %ux (shax t))
::  +en-iso: a @da to "2026-09-16T22:05:00Z", whole seconds
::
++  en-iso
  |=  when=@da
  ^-  @t
  =/  [[* y=@ud] mo=@ud [d=@ud h=@ud mi=@ud s=@ud *]]  (yore when)
  =/  yy=tape  ((d-co:co 4) y)
  =/  mm=tape  ((d-co:co 2) mo)
  =/  dd=tape  ((d-co:co 2) d)
  =/  hh=tape  ((d-co:co 2) h)
  =/  ii=tape  ((d-co:co 2) mi)
  =/  ss=tape  ((d-co:co 2) s)
  (crip "{yy}-{mm}-{dd}T{hh}:{ii}:{ss}Z")
::  ==  ids, from entropy the caller fetched
::
::  +hex-of: len lowercase hex digits of the low bits of n
::
++  hex-of
  |=  [n=@ len=@ud]
  ^-  @t
  (crip ((x-co:co len) (end [0 (mul 4 len)] n)))
++  rid-from    |=(eny=@ ^-(@ta `@ta`(hex-of eny 10)))
++  token-from  |=(eny=@ ^-(@t (hex-of (rsh [0 64] eny) 32)))
::  +ok-rid: ten lowercase hex digits
::
++  ok-rid
  |=  t=@t
  ^-  ?
  =/  tap=tape  (trip t)
  ?.  =(10 (lent tap))  |
  %+  levy  `tape`tap
  |=(c=@ |(&((gte c '0') (lte c '9')) &((gte c 'a') (lte c 'f'))))
::  +one-of: is this string one of the ones we allow
::
++  one-of  |=([t=@t opts=(list @t)] ^-(? (lien opts |=(o=@t =(o t)))))
::  +statuses: every status a registration may hold
::
++  statuses
  ^-  (list @t)
  ~['draft' 'waitlist' 'waiver' 'payment' 'assistance' 'complete' 'cancelled']
::  ==  json, read without crashing
::
++  gj                                          ::  a key's value, or null
  |=  [jon=json k=@t]
  ^-  json
  ?.  ?=([%o *] jon)  ~
  (fall (~(get by p.jon) k) ~)
++  has-key
  |=  [jon=json k=@t]
  ^-  ?
  ?.  ?=([%o *] jon)  |
  (~(has by p.jon) k)
++  gs                                          ::  a string, or ''
  |=  [jon=json k=@t]
  ^-  @t
  =/  v=json  (gj jon k)
  ?:(?=([%s *] v) p.v '')
++  gn                                          ::  a whole number
  |=  [jon=json k=@t]
  ^-  (unit @ud)
  =/  v=json  (gj jon k)
  ?.  ?=([%n *] v)  ~
  (rush p.v dem)
++  gsd                                         ::  a signed whole number
  |=  [jon=json k=@t]
  ^-  (unit @sd)
  =/  v=json  (gj jon k)
  ?.  ?=([%n *] v)  ~
  %+  rush  p.v
  %+  cook  |=([m=(unit @) n=@ud] ^-(@sd (new:si ?=(~ m) n)))
  ;~(plug (punt hep) dem)
++  gb                                          ::  a boolean, false when absent
  |=  [jon=json k=@t]
  ^-  ?
  =/  v=json  (gj jon k)
  ?:(?=([%b *] v) p.v |)
++  ga                                          ::  an array's items, or ~
  |=  [jon=json k=@t]
  ^-  (list json)
  =/  v=json  (gj jon k)
  ?:(?=([%a *] v) p.v ~)
++  gt                                          ::  an ISO time
  |=  [jon=json k=@t]
  ^-  (unit @da)
  =/  s=@t  (gs jon k)
  ?:(=('' s) ~ (de-iso s))
++  strings                                     ::  the strings in an array
  |=  l=(list json)
  ^-  (list @t)
  (murn l |=(j=json ?:(?=([%s *] j) `p.j ~)))
++  en-time        |=(d=@da ^-(json s+(en-iso d)))
++  en-maybe-time  |=(d=(unit @da) ^-(json ?~(d ~ (en-time u.d))))
++  en-num         |=(n=@ud ^-(json (numb:enjs:format n)))
::  ==  decoders: a request's JSON to a shape, or the field that failed
::
::  +over-cap: a string longer than max bytes
::
++  over-cap  |=([t=@t max=@ud] ^-(? (gth (met 3 t) max)))
::  +str-field: read a string, refusing one over its cap; strict refuses
::  an empty one too
::
++  str-field
  |=  [jon=json k=@t max=@ud strict=? label=@t]
  ^-  (each @t @t)
  =/  v=@t  (gs jon k)
  ?:  (over-cap v max)  [%| (rap 3 label ': over ' (crip (a-co:co max)) ' bytes' ~)]
  ?:  &(strict =('' v))  [%| (rap 3 label ': required' ~)]
  [%& v]
::  +is-email: something@something.something, loosely
::
++  is-email
  |=  t=@t
  ^-  ?
  =/  tap=tape  (trip t)
  ::  no space, tab or control character anywhere in it. This looks
  ::  pedantic and is not: 'weezruss12@ gmail.com' passed every other
  ::  test here, so the registration was taken, and then Stripe refused
  ::  the address and the pilgrim could not pay at all. Five attempts,
  ::  all answered 502, and nothing on the form to tell her why.
  ?:  (lien tap |=(c=@tD (lte c 32)))  |
  =/  at=(unit @ud)  (find "@" tap)
  ?~  at  |
  ?:  =(0 u.at)  |
  =/  dom=tape  (slag +(u.at) tap)
  =/  dot=(unit @ud)  (find "." dom)
  ?~  dot  |
  &((gth u.dot 0) (lth +(u.dot) (lent dom)))
::  +de-contact: strict is a submit (every field, a real email); a draft
::  needs only an email or a phone
::
++  de-contact
  |=  [jon=json strict=?]
  ^-  (each contact @t)
  =/  em  (str-field jon 'email' max-email strict 'email')
  ?:  ?=(%| -.em)  [%| p.em]
  ?:  &(strict !(is-email p.em))  [%| 'email: not an email address']
  =/  ph  (str-field jon 'phone' max-phone strict 'phone')
  ?:  ?=(%| -.ph)  [%| p.ph]
  =/  sr  (str-field jon 'street' max-street strict 'street')
  ?:  ?=(%| -.sr)  [%| p.sr]
  =/  ci  (str-field jon 'city' max-city strict 'city')
  ?:  ?=(%| -.ci)  [%| p.ci]
  =/  sa  (str-field jon 'state' max-state strict 'state')
  ?:  ?=(%| -.sa)  [%| p.sa]
  =/  zi  (str-field jon 'zip' max-zip strict 'zip')
  ?:  ?=(%| -.zi)  [%| p.zi]
  ?:  &(!strict =('' p.em) =('' p.ph))
    [%| 'contact: an email or a phone number is required']
  [%& [p.em p.ph p.sr p.ci p.sa p.zi]]
::  +de-person: one person, at index i for the error's name. Check-ins
::  are never read from input; the caller keeps the stored ones.
::
++  de-person
  |=  [jon=json strict=? i=@ud]
  ^-  (each person @t)
  =/  pre=@t  (rap 3 'people.' (crip (a-co:co i)) '.' ~)
  =/  fi  (str-field jon 'first' max-name strict (cat 3 pre 'first'))
  ?:  ?=(%| -.fi)  [%| p.fi]
  =/  la  (str-field jon 'last' max-name strict (cat 3 pre 'last'))
  ?:  ?=(%| -.la)  [%| p.la]
  =/  dj=json  (gj jon 'days')
  :-  %&
  :*  p.fi
      p.la
      (gb jon 'child')
      [(gb dj 'fri') (gb dj 'sat') (gb dj 'sun')]
      (gb jon 'sun_ten')
      (gb jon 'social_fri')
      (gb jon 'social_sat')
      (gb jon 'mass_fri')
      (gb jon 'mass_sat')
      (gb jon 'mass_sun')
      (gb jon 'holy_hour')
      (gb jon 'bus')
      (gb jon 'trolley')
      (gb jon 'first_bsc')
      (gb jon 'knight_dame')
      (gb jon 'volunteer')
      ~
  ==
::  +de-people: every person, or the first that failed
::
++  de-people
  |=  [raw=(list json) strict=? i=@ud acc=(list person)]
  ^-  (each (list person) @t)
  ?~  raw  [%& (flop acc)]
  =/  got  (de-person i.raw strict i)
  ?:  ?=(%| -.got)  [%| p.got]
  (de-people t.raw strict +(i) [p.got acc])
::  +together: everyone after the first takes the first's choices. Names,
::  child, first camino, knight or dame and volunteer stay their own.
::
++  together
  |=  people=(list person)
  ^-  (list person)
  ?~  people  ~
  =/  lead=person  i.people
  :-  lead
  %+  turn  t.people
  |=  p=person
  %_  p
    days        days.lead
    sun-ten     sun-ten.lead
    social-fri  social-fri.lead
    social-sat  social-sat.lead
    mass-fri    mass-fri.lead
    mass-sat    mass-sat.lead
    mass-sun    mass-sun.lead
    holy-hour   holy-hour.lead
    bus         bus.lead
    trolley     trolley.lead
  ==
::  +de-input: the form. strict is a submit or an edit; a draft is not.
::
++  de-input
  |=  [jon=json strict=?]
  ^-  (each input @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  track=@t  (gs jon 'track')
  ?.  ?=(?(%full %bambino) track)  [%| 'track: full or bambino']
  =/  ct  (de-contact (gj jon 'contact') strict)
  ?:  ?=(%| -.ct)  [%| p.ct]
  =/  org  (str-field jon 'org' max-org | 'org')
  ?:  ?=(%| -.org)  [%| p.org]
  =/  why  (str-field jon 'why' max-why | 'why')
  ?:  ?=(%| -.why)  [%| p.why]
  =/  raw=(list json)  (ga jon 'people')
  ?:  &(strict ?=(~ raw))  [%| 'people: at least one person']
  ?:  (gth (lent raw) max-party)  [%| (rap 3 'people: over ' (crip (a-co:co max-party)) ~)]
  =/  ps  (de-people raw strict 0 ~)
  ?:  ?=(%| -.ps)  [%| p.ps]
  =/  tog=?  (gb jon 'together')
  =/  people=(list person)  ?:(tog (together p.ps) p.ps)
  ::  after +together, so a party copying the first person's weekend is
  ::  cut down too
  =/  final=(list person)
    ?.  =(%bambino track)  people
    (turn people only-sunday)
  [%& [track p.ct p.org p.why (gb jon 'assistance') tog final]]
::  +only-sunday: what a Bambino Camino pilgrim is signed up for.
::
::  The Bambino Camino is Sunday, and it is the short walk from Vilano
::  Beach. Nothing else in the weekend is theirs to choose. This clears
::  the rest rather than trusting the page to hide it, because the
::  roster, the day counts, the reports and both spreadsheets all read
::  the stored person: a Friday Mass left set on a Bambino pilgrim would
::  put them on Friday's list and in Friday's numbers, for a day they
::  never signed up for.
::
::  The motorcoach is left alone. It is not a day's event, and a Bambino
::  pilgrim needs the ride to the start like anyone else.
::
++  only-sunday
  |=  p=person
  ^-  person
  %=  p
    days        [fri=| sat=| sun=sun.days.p]
    sun-ten     |
    mass-fri    |
    mass-sat    |
    holy-hour   |
    social-fri  |
    social-sat  |
  ==
::  +keep-checkins: an edit replaces the people but keeps each person's
::  check-ins with that person. A check-in follows its person by name,
::  so removing someone from the middle of a party, or putting the party
::  in another order, leaves every check-in on the one who checked in.
::  Keeping them by position moved them: drop the first of three and the
::  second inherited the first's day while the third lost theirs. Only a
::  person whose name matches nobody (a name fix on the beach) falls back
::  to the place they stand, and only when the person who stood there is
::  not still in the party under their own name.
::
++  keep-checkins
  |=  [old=(list person) new=(list person)]
  ^-  (list person)
  ?~  new  ~
  =/  all=(list person)  new
  =/  nn=@ud  (lent all)
  =/  no=@ud  (lent old)
  =/  by-name=(list (unit @ud))  (name-claims old all)
  =/  taken=(set @ud)  (silt (murn by-name same))
  =/  j=@ud  0
  =/  acc=(list person)  ~
  |-  ^-  (list person)
  ?:  =(j nn)  (flop acc)
  =/  p=person  (snag j all)
  =/  k=(unit @ud)
    =/  hit=(unit @ud)  (snag j by-name)
    ?^  hit  hit
    ?.  (lth j no)  ~
    ?:  (~(has in taken) j)  ~
    =/  there=person  (snag j old)
    ?:  (lien all |=(q=person (same-person there q)))  ~
    `j
  =/  c=(map @tas checkin)  ?~(k ~ checkins:(snag u.k old))
  $(j +(j), acc [p(checkins c) acc])
::  +name-claims: for each new person, the first old person of the same
::  name not already claimed by an earlier one. Two of one name in a
::  party pair up in order.
::
++  name-claims
  |=  [old=(list person) new=(list person)]
  ^-  (list (unit @ud))
  =/  taken=(set @ud)  ~
  =/  acc=(list (unit @ud))  ~
  |-  ^-  (list (unit @ud))
  ?~  new  (flop acc)
  =/  k=(unit @ud)  (first-free old i.new taken 0)
  %=  $
    new    t.new
    acc    [k acc]
    taken  ?~(k taken (~(put in taken) u.k))
  ==
++  first-free
  |=  [old=(list person) p=person taken=(set @ud) k=@ud]
  ^-  (unit @ud)
  ?~  old  ~
  ?:  &(!(~(has in taken) k) (same-person i.old p))  `k
  $(old t.old, k +(k))
::  +same-person: the same first and last name, case aside
::
++  same-person
  |=  [a=person b=person]
  ^-  ?
  (name-is b first.a last.a)
++  name-is
  |=  [p=person first=@t last=@t]
  ^-  ?
  &(=((low first.p) (low first)) =((low last.p) (low last)))
::  ==  signatures
::
::  +sets-for: how many people of this name and age the records satisfy.
::  An adult: each self or paper record. A child: each paper record, and
::  each pair of guardian records whose signers differ.
::
++  sets-for
  |=  [p=person sigs=(list sig)]
  ^-  @ud
  =/  mine=(list sig)
    (skim sigs |=(s=sig &(=(child.s child.p) (name-is p first.s last.s))))
  =/  paper=@ud  (lent (skim mine |=(s=sig =(%paper role.s))))
  ?.  child.p  (add paper (lent (skim mine |=(s=sig =(%self role.s)))))
  =/  g=(list @t)
    (turn (skim mine |=(s=sig =(%guardian role.s))) |=(s=sig (low (trim-space signer.s))))
  (add paper (pairs-of g))
::  +pairs-of: the most pairs of two different signers these make
::
++  pairs-of
  |=  g=(list @t)
  ^-  @ud
  =/  n=@ud  (lent g)
  =/  top=@ud  (roll (turn g |=(a=@t (lent (skim g |=(b=@t =(a b)))))) max)
  ?:((gth (mul 2 top) n) (sub n top) (div n 2))
::  +signed-people: for each person in order, signed or not. Two people
::  of one name and age need two sets, claimed in party order as
::  +name-claims claims check-ins. A party whose waiver an organizer
::  marked paper before signatures existed counts as signed throughout.
::
++  signed-people
  |=  [people=(list person) sigs=(list sig) paper=?]
  ^-  (list ?)
  =/  seen=(list person)  ~
  |-  ^-  (list ?)
  ?~  people  ~
  =/  k=@ud
    (lent (skim seen |=(q=person &(=(child.q child.i.people) (same-person q i.people)))))
  :-  |(paper (lth k (sets-for i.people sigs)))
  $(people t.people, seen [i.people seen])
++  party-paper  |=(r=reg ^-(? =(%paper method.waiver.r)))
::  +sign-token: the token that opens only the signing page, so a link
::  forwarded to the rest of the party cannot edit or cancel
::
++  sign-token  |=(tok=@t ^-(@t (hex-of (shax (cat 3 tok 'sign')) 16)))
::  +ok-mark: a drawn signature as the page sends it, moves and lines
::  in whole or decimal numbers, at most 16 KB
::
++  ok-mark
  |=  t=@t
  ^-  ?
  ?:  |(=('' t) (gth (met 3 t) 16.384))  |
  %+  levy  (trip t)
  |=(c=@ |(&((gte c '0') (lte c '9')) (lien "MLml .-" |=(d=@ =(c d)))))
::  +pdf-hash: sha-256 of a file, as sha256sum prints it
::
++  pdf-hash
  |=  m=mime
  ^-  @t
  (crip ((x-co:co 64) (rev 3 32 (shay p.q.m q.q.m))))
::  +en-sig: a record, whole
::
++  en-sig
  |=  s=sig
  ^-  json
  %-  pairs:enjs:format
  :~  ['first' s+first.s]  ['last' s+last.s]  ['child' b+child.s]
      ['role' s+role.s]  ['signer' s+signer.s]  ['mark' s+mark.s]
      ['at' (en-time at.s)]  ['by' s+by.s]  ['ip' s+ip.s]  ['ua' s+ua.s]
      ['doc' s+doc.s]  ['consent' s+consent.s]
  ==
::  +de-sigs: a party's records. One that does not read is skipped
::  rather than failing the party: the file holds evidence, and the
::  backup carries it whole whatever this makes of it.
::
++  de-sigs
  |=  jon=json
  ^-  (list sig)
  %+  murn  ?:(?=([%a *] jon) p.jon ~)
  |=  j=json
  ^-  (unit sig)
  ?.  ?=([%o *] j)  ~
  =/  at=(unit @da)  (gt j 'at')
  ?~  at  ~
  =/  role=@t  (gs j 'role')
  ?.  (one-of role ~['self' 'guardian' 'paper'])  ~
  :-  ~
  :*  (gs j 'first')  (gs j 'last')  (gb j 'child')  `@tas`role
      (gs j 'signer')  (gs j 'mark')  u.at  (gs j 'by')  (gs j 'ip')
      (gs j 'ua')  (gs j 'doc')  (gs j 'consent')
  ==
::  +en-sign-people: the party as the signing page and the backoffice
::  read it: each person, signed or not, and for a child the guardians
::  who have signed so far
::
++  en-sign-people
  |=  [r=reg sigs=(list sig)]
  ^-  json
  =/  ok=(list ?)  (signed-people people.r sigs (party-paper r))
  :-  %a
  =/  i=@ud  0
  |-  ^-  (list json)
  ?~  people.r  ~
  =/  p=person  i.people.r
  =/  g=(list json)
    %+  murn  sigs
    |=  s=sig
    ^-  (unit json)
    ?.  &(=(%guardian role.s) child.p child.s (name-is p first.s last.s))  ~
    `s+signer.s
  :_  $(people.r t.people.r, ok ?~(ok ~ t.ok), i +(i))
  %-  pairs:enjs:format
  :~  ['i' (en-num i)]  ['first' s+first.p]  ['last' s+last.p]
      ['child' b+child.p]  ['signed' b+?~(ok | i.ok)]  ['guardians' a+g]
  ==
::  +sign-why: why the writer would refuse this signature, or ~. The
::  route asks the same, so the page hears the reason.
::
++  sign-why
  |=  [r=reg sigs=(list sig) s=sig want=@t]
  ^-  (unit [code=@ud tag=@t why=@t])
  =/  named=(list person)
    (skim people.r |=(p=person (name-is p first.s last.s)))
  ?~  named  `[404 'person' 'no such person in this party']
  =/  them=(list person)
    (skim `(list person)`named |=(p=person =(child.p child.s)))
  ?~  them  `[400 'role' 'the party changed: reload']
  =/  p=person  i.them
  =/  n=@ud  (lent `(list person)`them)
  ?.  ?|  =(%paper role.s)
          &(=(%self role.s) !child.p)
          &(=(%guardian role.s) child.p)
      ==
    `[400 'role' 'role: self for an adult, guardian for a child']
  ?.  =(doc.s want)  `[409 'stale' 'the waiver changed: reload the page']
  ?:  =(%paper role.s)  ~
  ?.  (ok-mark mark.s)  `[400 'mark' 'mark: draw a signature']
  ?:  =('' consent.s)  `[400 'consent' 'consent: tick the box']
  =/  who=@t  (trim-space signer.s)
  ?:  =('' who)  `[400 'signer' 'signer: type your name']
  ?:  (gte (sets-for p sigs) n)  `[409 'signed' 'already signed']
  ?.  =(%guardian role.s)  ~
  =/  mine=@ud
    %-  lent
    %+  skim  sigs
    |=  x=sig
    ?&  =(%guardian role.x)  child.x  (name-is p first.x last.x)
        =((low (trim-space signer.x)) (low who))
    ==
  ?:  (gte mine n)  `[409 'twice' 'a second guardian must sign, not the same one']
  ~
::  +merge-json: b laid over a. Objects merge key by key, all the way
::  down; anything else in b, null included, replaces what a had.
::
++  merge-json
  |=  [a=json b=json]
  ^-  json
  ?.  &(?=([%o *] a) ?=([%o *] b))  b
  =/  acc=(map @t json)  p.a
  =/  kv=(list [k=@t v=json])  ~(tap by p.b)
  |-  ^-  json
  ?~  kv  [%o acc]
  =/  was=json  (fall (~(get by acc) k.i.kv) ~)
  $(kv t.kv, acc (~(put by acc) k.i.kv (merge-json was v.i.kv)))
::  +person-at: the person a check-in tap means. A tap carries the index
::  the phone saw and, from version 21, that person's name and the size
::  of the party as the phone saw it (seen, 0 when not sent). The index
::  wins while the name still matches it; after an edit moved people,
::  the name finds them. A name nobody in the party has is a spelling
::  fixed since the phone read the roster when the party is the size it
::  was, so the index stands; when the size changed, someone left, and
::  the tap is refused rather than landing on whoever now stands at that
::  index. A tap with no name (an older phone's queue) is the index.
::
++  person-at
  |=  [people=(list person) i=@ud first=@t last=@t seen=@ud]
  ^-  (unit @ud)
  =/  n=@ud  (lent people)
  ?:  &(=('' first) =('' last))
    ?:((lth i n) `i ~)
  ?:  &((lth i n) (name-is (snag i people) first last))  `i
  =/  k=@ud  0
  |-  ^-  (unit @ud)
  ?~  people
    ?:  &(=(seen n) (lth i n))  `i
    ~
  ?:  (name-is i.people first last)  `k
  $(people t.people, k +(k))
::  ==  settings
::
++  de-settings
  |=  jon=json
  ^-  settings
  =/  fj=json  (gj jon 'fees')
  =/  cj=json  (gj jon 'caps')
  =/  wj=json  (gj jon 'window')
  =/  hours=@ud  (fall (gn jon 'hold_hours') 48)
  =/  mode=@t  (gs (gj jon 'providers') 'mode')
  =/  offset=@sd  (fall (gsd (gj jon 'event') 'utc_offset_hours') -5)
  :*  :*  (fall (gn fj 'full') 7.500)
          (fall (gn fj 'bambino') 2.500)
          (fall (gn fj 'suggested_full') 15.000)
      ==
      :*  (fall (gn cj 'full') 325)
          (fall (gn cj 'bambino') 25)
          (fall (gn cj 'social_fri') 300)
          (fall (gn cj 'social_sat') 200)
          (fall (gn cj 'late_adds') 50)
      ==
      (mul hours ~h1)
      (gt wj 'open')
      (gt wj 'close')
      (gt wj 'change_cutoff')
      ?:(=('live' mode) %live %stub)
      offset
      (de-owed (gj jon 'fee_overrides'))
      (de-capacity (gj jon 'at_capacity'))
  ==
::  +de-capacity: which tracks the organizers have called full. An object
::  names them one at a time; a bare boolean, which is how the setting
::  was first written, means both.
::
++  de-capacity
  |=  jon=json
  ^-  [full=? bambino=?]
  =/  both=?  ?:(?=([%b *] jon) p.jon |)
  [|(both (gb jon 'full')) |(both (gb jon 'bambino'))]
::  +de-owed: the organizers' own figure for a party, by registration, in
::  cents. A key that is not a rid, or a value that is not a number, is
::  dropped rather than refusing the whole document.
::
++  de-owed
  |=  jon=json
  ^-  (map @ta @ud)
  ?.  ?=([%o *] jon)  ~
  %-  ~(gas by *(map @ta @ud))
  %+  murn  ~(tap by p.jon)
  |=  [k=@t v=json]
  ^-  (unit [@ta @ud])
  ?.  (ok-rid k)  ~
  ?.  ?=([%n *] v)  ~
  =/  n=(unit @ud)  (rush p.v dem)
  ?~  n  ~
  `[`@ta`k u.n]
++  window-open
  |=  [s=settings now=@da]
  ^-  ?
  ?&  ?~(open.s & (gte now u.open.s))
      ?~(close.s & (lth now u.close.s))
  ==
++  changes-open
  |=  [s=settings now=@da]
  ^-  ?
  ?~(cutoff.s & (lth now u.cutoff.s))
::  ==  fees
::
::  +walks: a person who needs a spot on the track
::
++  walks
  |=  [track=@tas p=person]
  ^-  ?
  ?:  =(%bambino track)  sun.days.p
  |(fri.days.p sat.days.p sun.days.p)
++  walkers
  |=  [track=@tas people=(list person)]
  ^-  @ud
  (lent (skim people |=(p=person (walks track p))))
::  +fee: the track fee, walker or not. A non-walker registers, pays and
::  attends the socials like anyone; only the cap ignores them.
::
++  fee
  |=  [s=settings track=@tas p=person]
  ^-  @ud
  ?:(=(%bambino track) bambino.fees.s full.fees.s)
++  fees-total
  |=  [s=settings r=reg]
  ^-  @ud
  ::  An organizer's own figure stands instead of the sum: a part
  ::  scholarship, or a figure agreed with somebody on the wait list.
  ::  It is set per registration and it does not move when the party
  ::  does, so adding a person to a party whose fee was set by hand does
  ::  not quietly undo the decision. Every fee the app shows or charges
  ::  comes through here, so the figure reaches the roster, the reports,
  ::  the spreadsheets, what is owed and what Stripe is asked for.
  =/  hit=(unit @ud)  (~(get by owed.s) id.r)
  ?^  hit  u.hit
  (roll (turn people.r |=(p=person (fee s track.r p))) add)
::  +owed: what is still to be paid. The fee for the party as it stands
::  now, less what has already been taken. An edit that adds a person
::  raises the first and not the second, so the difference is the thing
::  left to charge. A gift is not counted against the fee: it was given
::  on purpose, and stays given.
::
++  owed
  |=  [s=settings r=reg]
  ^-  @ud
  ::  a granted assistance is not a debt. The organizers waived the fee,
  ::  so the record carries the whole fee and nothing taken, and that is
  ::  the settled state rather than a shortfall. Without this an edit to
  ::  such a registration would stand it back at the payment step and
  ::  ask the fee of somebody who was excused it.
  ?:  ?=(%assistance method.payment.r)  0
  =/  f=@ud  (fees-total s r)
  ?:  (gte amount.payment.r f)  0
  (sub f amount.payment.r)
::  ==  the cap fold
::
::  +counted: does this registration hold spots right now? Complete and
::  assistance always; a waiver or payment hold only within the hold
::  window, unless an organizer made it.
::
++  counted
  |=  [s=settings r=reg now=@da]
  ^-  ?
  ?+  status.r  |
    ?(%complete %assistance)  &
    ?(%waiver %payment)  |(=(%admin source.r) (gth amount.payment.r 0) (lth now (add updated.r hold.s)))
  ==
++  tally
  |=  [s=settings regs=(list reg) now=@da]
  ^-  counts
  =|  c=counts
  |-  ^-  counts
  ?~  regs  c
  =/  r=reg  i.regs
  ?:  =(%waitlist status.r)  $(regs t.regs, c c(waitlist +(waitlist.c)))
  ?.  (counted s r now)  $(regs t.regs)
  =/  w=@ud  (walkers track.r people.r)
  =/  sf=@ud  (lent (skim people.r |=(p=person social-fri.p)))
  =/  ss=@ud  (lent (skim people.r |=(p=person social-sat.p)))
  =/  c2=counts  c(social-fri (add social-fri.c sf), social-sat (add social-sat.c ss))
  ::  an exempt party attends the socials and counts against no track cap
  ?:  exempt.r  $(regs t.regs, c c2)
  ?:  =(%admin source.r)  $(regs t.regs, c c2(late (add late.c2 w)))
  ?:  =(%bambino track.r)  $(regs t.regs, c c2(bambino (add bambino.c2 w)))
  $(regs t.regs, c c2(full (add full.c2 w)))
::  +decide-submit: a spot or the wait list
::
++  decide-submit
  |=  [s=settings c=counts track=@tas people=(list person)]
  ^-  ?(%waiver %waitlist)
  =/  w=@ud  (walkers track people)
  ?:  =(0 w)  %waiver
  ::  The organizers can call a track full. Then a new party on it joins
  ::  the wait list whatever the arithmetic says, so a place freed by a
  ::  hold that lapsed goes to somebody who has been waiting rather than
  ::  to whoever happens to be on the page.
  ::
  ::  Per track, and below this split, on purpose: the wait list is a
  ::  queue per track, and closing a track nobody is queued for would
  ::  turn registrations away to protect nothing. A party that walks on
  ::  no day is let through above either way: it takes no walking place.
  ?:  =(%bambino track)
    ?:  bambino.at-capacity.s  %waitlist
    ?:((lte (add bambino.c w) bambino.caps.s) %waiver %waitlist)
  ?:  full.at-capacity.s  %waitlist
  ?:((lte (add full.c w) full.caps.s) %waiver %waitlist)
::  +room-for: does this registration have a spot right now? A counted
::  hold has it by definition. A lapsed one is decided again against
::  the tree without itself, exactly like a fresh submit.
::
++  room-for
  |=  [s=settings regs=(list reg) r=reg now=@da]
  ^-  ?
  ?:  (counted s r now)  &
  =/  others=(list reg)  (skip regs |=(o=reg =(id.r id.o)))
  ::  at-capacity is cleared for this question on purpose. It is there to
  ::  hold newcomers out, not to throw out somebody who is already part
  ::  way through; whether their own lapsed hold still has a place is a
  ::  question about the caps alone.
  =(%waiver (decide-submit s(at-capacity [| |]) (tally s others now) track.r people.r))
::  +position-of: where a wait listed registration stands, oldest
::  first, ties broken by id. 0 when it is not on the wait list.
::
++  position-of
  |=  [regs=(list reg) r=reg]
  ^-  @ud
  ?.  =(%waitlist status.r)  0
  %+  add  1
  %-  lent
  %+  skim  regs
  |=  o=reg
  ?.  =(%waitlist status.o)  |
  ?:  (lth created.o created.r)  &
  &(=(created.o created.r) (lth id.o id.r))
::  +tpl-ok: ~, or why this template must not go to this registration.
::
::  A template that makes a claim about where somebody stands is refused
::  when the record says otherwise. "A spot opened for you on the Baby
::  Steps Camino" went to Meg Lyons three times while she sat on the
::  wait list, because resending a template asked only whether the ship
::  knows the name, not whether the thing it says is true.
::
::  Only the four that assert a status. `manage` is a link and `reminder`
::  says they are not finished; both are true in any state. The two
::  assistance ones are a judgement an organizer may want to repeat, so
::  they are left alone.
::
++  tpl-ok
  |=  [tpl=@t r=reg]
  ^-  (unit @t)
  ?:  =('promoted' tpl)
    ?.  ?=(?(%waiver %payment %assistance %complete) status.r)
      `'promoted: no spot has opened for them, so that email would not be true'
    ~
  ?:  =('waitlist' tpl)
    ?.  =(%waitlist status.r)  `'waitlist: they are not on the wait list'
    ~
  ?:  =('confirmation' tpl)
    ?.  =(%complete status.r)  `'confirmation: their registration is not complete'
    ~
  ?:  =('cancelled' tpl)
    ?.  =(%cancelled status.r)  `'cancelled: their registration is not cancelled'
    ~
  ?:  =('sign' tpl)
    ?.  =(%complete status.r)  `'sign: their registration is not complete'
    ~
  ~
::  +socials-ok: ~, or the social that is sold out
::
++  socials-ok
  |=  [s=settings c=counts people=(list person) was=(list person)]
  ^-  (unit @t)
  =/  sf=@ud  (lent (skim people |=(p=person social-fri.p)))
  =/  ss=@ud  (lent (skim people |=(p=person social-sat.p)))
  ::  `was` is what this party already holds, so an edit is judged on
  ::  what it ADDS. A social can end up over its cap - +do-promote
  ::  checks none of them - and when it does, refusing on the total
  ::  alone froze every registration on the ship, including the ones
  ::  taking no seat at that social at all. A new party passes ~ here
  ::  and is judged on the whole of what it asks for, as before.
  =/  wf=@ud  (lent (skim was |=(p=person social-fri.p)))
  =/  ws=@ud  (lent (skim was |=(p=person social-sat.p)))
  ?:  ?&((gth sf wf) (gth (add social-fri.c sf) social-fri.caps.s))  `'social_fri: sold out'
  ?:  ?&((gth ss ws) (gth (add social-sat.c ss) social-sat.caps.s))  `'social_sat: sold out'
  ~
::  ==  the status machine
::
++  transition-ok
  |=  [from=@tas to=@tas]
  ^-  ?
  ?+  from  |
    %draft       ?=(?(%waitlist %waiver) to)
    %waitlist    ?=(?(%waiver %cancelled) to)
    %waiver      ?=(?(%payment %assistance %waitlist %cancelled) to)
    ::  a pilgrim at the payment step may ask for assistance instead,
    ::  which is also where a declined one lands, so the door goes both
    ::  ways: the organizers decide, and they can be asked twice
    %payment     ?=(?(%complete %assistance %waitlist %cancelled) to)
    %assistance  ?=(?(%complete %payment %cancelled) to)
    ::  a completed registration that grows: adding a person raises the
    ::  fee above what was taken, and the only way to collect the rest
    ::  is to stand the registration back at the payment step
    %complete    ?=(?(%payment %cancelled) to)
    %cancelled   ?=(?(%waitlist %waiver %payment %assistance %complete) to)
  ==
++  after-waiver  |=(r=reg ^-(@tas ?:(assistance.r %assistance %payment)))
++  active        |=(r=reg ^-(? !?=(?(%draft %cancelled) status.r)))
++  note-hist
  |=  [r=reg by=@t what=@t now=@da]
  ^-  reg
  =/  h=(list step)  (snoc history.r [now by what])
  =/  n=@ud  (lent h)
  r(updated now, history ?:((gth n max-history) (slag (sub n max-history) h) h))
++  set-status
  |=  [r=reg to=@tas by=@t what=@t now=@da]
  ^-  reg
  (note-hist r(status to) by what now)
::  +reinstate: a cancelled registration back to the status the cancel
::  left. ~ when it was never cancelled, or when no prior was kept.
::
++  reinstate
  |=  [r=reg by=@t now=@da]
  ^-  (unit reg)
  ?.  =(%cancelled status.r)  ~
  ?:  =(%$ prior.r)  ~
  ?.  (transition-ok %cancelled prior.r)  ~
  `(set-status r prior.r by 'reinstated' now)
::  +new-reg: a registration from a form, as a draft
::
++  new-reg
  |=  [id=@ta token=@t source=@tas in=input now=@da]
  ^-  reg
  :*  id  %draft  track.in  source  now  now
      contact.in  org.in  why.in  assistance.in  together.in  people.in
      [%none 0 0 ~ '' | '']
      [%none '' %none ~]
      token  0  ''  ~  |  %$
  ==
::  +with-input: an edit onto an existing registration
::
++  with-input
  |=  [r=reg in=input]
  ^-  reg
  %_  r
    track       track.in
    contact     contact.in
    org         org.in
    why         why.in
    assistance  assistance.in
    together    together.in
    people      (keep-checkins people.r people.in)
  ==
::  ==  encoders
::
++  en-person
  |=  p=person
  ^-  json
  %-  pairs:enjs:format
  :~  ['first' s+first.p]
      ['last' s+last.p]
      ['child' b+child.p]
      ['days' (pairs:enjs:format ~[['fri' b+fri.days.p] ['sat' b+sat.days.p] ['sun' b+sun.days.p]])]
      ['sun_ten' b+sun-ten.p]
      ['social_fri' b+social-fri.p]
      ['social_sat' b+social-sat.p]
      ['mass_fri' b+mass-fri.p]
      ['mass_sat' b+mass-sat.p]
      ['mass_sun' b+mass-sun.p]
      ['holy_hour' b+holy-hour.p]
      ['bus' b+bus.p]
      ['trolley' b+trolley.p]
      ['first_bsc' b+first-bsc.p]
      ['knight_dame' b+knight-dame.p]
      ['volunteer' b+volunteer.p]
      :-  'checkins'
      %-  pairs:enjs:format
      %+  turn  ~(tap by checkins.p)
      |=([d=@tas c=checkin] [d (pairs:enjs:format ~[['at' (en-time at.c)] ['by' s+by.c]])])
  ==
++  en-contact
  |=  c=contact
  ^-  json
  %-  pairs:enjs:format
  :~  ['email' s+email.c]  ['phone' s+phone.c]  ['street' s+street.c]
      ['city' s+city.c]  ['state' s+state.c]  ['zip' s+zip.c]
  ==
++  en-payment
  |=  p=payment
  ^-  json
  %-  pairs:enjs:format
  :~  ['method' s+method.p]  ['amount' (en-num amount.p)]  ['gift' (en-num gift.p)]
      ['at' (en-maybe-time at.p)]  ['ref' s+ref.p]  ['refunded' b+refunded.p]  ['note' s+note.p]
  ==
++  en-waiver
  |=  w=waiver
  ^-  json
  %-  pairs:enjs:format
  :~  ['method' s+method.w]  ['envelope' s+envelope.w]  ['status' s+status.w]  ['at' (en-maybe-time at.w)]
  ==
++  en-step
  |=  s=step
  ^-  json
  (pairs:enjs:format ~[['at' (en-time at.s)] ['by' s+by.s] ['what' s+what.s]])
::  +en-reg: the organizer's view. The token never leaves in a view.
::
++  en-reg
  |=  [r=reg fees=@ud position=@ud]
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.r]
      ['status' s+status.r]
      ['track' s+track.r]
      ['source' s+source.r]
      ['created' (en-time created.r)]
      ['updated' (en-time updated.r)]
      ['contact' (en-contact contact.r)]
      ['org' s+org.r]
      ['why' s+why.r]
      ['assistance' b+assistance.r]
      ['together' b+together.r]
      ['people' a+(turn people.r en-person)]
      ['payment' (en-payment payment.r)]
      ['waiver' (en-waiver waiver.r)]
      ['position' (en-num position)]
      ['fees' (en-num fees)]
      ['notes' s+notes.r]
      ['exempt' b+exempt.r]
      ['prior' s+prior.r]
      ['history' a+(turn history.r en-step)]
  ==
::  +en-reg-pilgrim: the same without the organizers' own fields
::
++  en-reg-pilgrim
  |=  [r=reg fees=@ud position=@ud]
  ^-  json
  =/  j=json  (en-reg r fees position)
  ?.  ?=([%o *] j)  j
  =/  m=(map @t json)  p.j
  =.  m  (~(del by m) 'notes')
  =.  m  (~(del by m) 'history')
  =.  m  (~(del by m) 'exempt')
  =.  m  (~(del by m) 'prior')
  [%o m]
::  +en-reg-full: every field, the token too. A backup must round-trip,
::  so this encoder hides nothing and computes nothing.
::
++  en-reg-full
  |=  r=reg
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.r]
      ['status' s+status.r]
      ['track' s+track.r]
      ['source' s+source.r]
      ['created' (en-time created.r)]
      ['updated' (en-time updated.r)]
      ['contact' (en-contact contact.r)]
      ['org' s+org.r]
      ['why' s+why.r]
      ['assistance' b+assistance.r]
      ['together' b+together.r]
      ['people' a+(turn people.r en-person)]
      ['payment' (en-payment payment.r)]
      ['waiver' (en-waiver waiver.r)]
      ['token' s+token.r]
      ['position' (en-num position.r)]
      ['notes' s+notes.r]
      ['history' a+(turn history.r en-step)]
      ['exempt' b+exempt.r]
      ['prior' s+prior.r]
  ==
::  +en-row: one roster row. Flat, so the backoffice filters and sorts
::  the whole roster in the browser without reading each registration.
::
++  en-row
  |=  [r=reg fees=@ud position=@ud]
  ^-  json
  =/  names=(list @t)  (turn people.r |=(p=person (rap 3 last.p ', ' first.p ~)))
  =/  w=@ud  (walkers track.r people.r)
  %-  pairs:enjs:format
  :~  ['id' s+id.r]
      ['status' s+status.r]
      ['track' s+track.r]
      ['source' s+source.r]
      ['created' (en-time created.r)]
      ['updated' (en-time updated.r)]
      ['email' s+email.contact.r]
      ['phone' s+phone.contact.r]
      ['state' s+state.contact.r]
      ['org' s+org.r]
      ['names' a+(turn names |=(n=@t ^-(json s+n)))]
      ['people' (en-num (lent people.r))]
      ['walkers' (en-num w)]
      ['position' (en-num position)]
      ['fees' (en-num fees)]
      ['paid' s+method.payment.r]
      ['amount' (en-num amount.payment.r)]
      ['gift' (en-num gift.payment.r)]
      ['refunded' b+refunded.payment.r]
      ['waiver' s+status.waiver.r]
      ['exempt' b+exempt.r]
      ['assistance' b+assistance.r]
      ::  taken off the wait list by an organizer: a party at the waiver
      ::  step that is waiting on the emailed links, not one that stopped
      ['promoted' b+(lien history.r |=(s=step =(promote-what what.s)))]
      ::  anyone in the party, not everyone: the filter is for finding
      ::  the people who need shepherding, and a returning pilgrim who
      ::  brings a newcomer still has a newcomer with them
      ['first_bsc' b+(lien people.r |=(p=person first-bsc.p))]
      ['knight_dame' b+(lien people.r |=(p=person knight-dame.p))]
      ['volunteer' b+(lien people.r |=(p=person volunteer.p))]
      ['nonwalker' [%b =(0 w)]]
      ['plan' (en-plan people.r)]
      ['checked' (en-checked people.r)]
      ['self' (en-self people.r)]
  ==
::  +en-checked: how many of the party are checked in, per day, so the
::  backoffice roster shows a tick without reading each registration
::
++  en-checked
  |=  people=(list person)
  ^-  json
  =/  many
    |=  day=@tas
    ^-  json
    (en-num (lent (skim people |=(p=person (~(has by checkins.p) day)))))
  (pairs:enjs:format ~[['fri' (many %fri)] ['sat' (many %sat)] ['sun' (many %sun)]])
::  +en-self: of those, how many checked themselves in from their link
::
++  en-self
  |=  people=(list person)
  ^-  json
  =/  many
    |=  day=@tas
    ^-  json
    =/  mine  |=(p=person =([~ 'pilgrim'] (bind (~(get by checkins.p) day) |=(c=checkin by.c))))
    (en-num (lent (skim people mine)))
  (pairs:enjs:format ~[['fri' (many %fri)] ['sat' (many %sat)] ['sun' (many %sun)]])
::  +en-plan: how many of the party plan each day and each activity, so
::  the reports add up without reading every registration whole
::
++  en-plan
  |=  people=(list person)
  ^-  json
  =/  many  |=(f=$-(person ?) ^-(json (en-num (lent (skim people f)))))
  %-  pairs:enjs:format
  :~  ['fri' (many |=(p=person fri.days.p))]
      ['sat' (many |=(p=person sat.days.p))]
      ['sun' (many |=(p=person sun.days.p))]
      ['sun_ten' (many |=(p=person &(sun.days.p sun-ten.p)))]
      ['social_fri' (many |=(p=person social-fri.p))]
      ['social_sat' (many |=(p=person social-sat.p))]
      ['mass_fri' (many |=(p=person mass-fri.p))]
      ['mass_sat' (many |=(p=person mass-sat.p))]
      ['mass_sun' (many |=(p=person mass-sun.p))]
      ['holy_hour' (many |=(p=person holy-hour.p))]
      ['bus' (many |=(p=person bus.p))]
      ['trolley' (many |=(p=person trolley.p))]
      ['first_bsc' (many |=(p=person first-bsc.p))]
      ['children' (many |=(p=person child.p))]
      ['knight_dame' (many |=(p=person knight-dame.p))]
      ['volunteer' (many |=(p=person volunteer.p))]
  ==
::  ==  the check-in
::
::  +checkin-day: the day a check-in names, or ~
::
++  checkin-day
  |=  t=@t
  ^-  (unit @tas)
  ?:  =('fri' t)  `%fri
  ?:  =('sat' t)  `%sat
  ?:  =('sun' t)  `%sun
  ~
::  +event-days: the event's dates from settings.json, in order
::
++  event-days
  |=  sj=json
  ^-  (list @t)
  %+  scag  3
  %+  murn  (ga (gj sj 'event') 'days')
  |=(j=json ?:(?=([%s *] j) `p.j ~))
::  +local-date: the calendar date where the event is, as the text
::  +en-iso writes, cut at the day. The ship's clock is UTC; a Friday
::  evening in Florida is already Saturday in UTC.
::
++  local-date
  |=  [offset=@sd now=@da]
  ^-  @t
  =/  span=@dr  (mul ~h1 (abs:si offset))
  =/  local=@da  ?:((syn:si offset) (add now span) (sub now span))
  (end [3 10] (en-iso local))
::  +event-day: which event day it is now where the event is, or ~ when
::  it is not one. The first date is Friday, the second Saturday, the
::  third Sunday, as the check-in app assumes.
::
++  event-day
  |=  [days=(list @t) offset=@sd now=@da]
  ^-  (unit @tas)
  =/  today=@t  (local-date offset now)
  =/  names=(list @tas)  ~[%fri %sat %sun]
  |-  ^-  (unit @tas)
  ?~  days  ~
  ?~  names  ~
  ?:  =(today i.days)  `i.names
  $(days t.days, names t.names)
::  +event-over: is the last event day behind us where the event is?
::  Dates are compared as text with +aor: as atoms a cord's last
::  character is its most significant, which is not date order.
::
++  event-over
  |=  [days=(list @t) offset=@sd now=@da]
  ^-  ?
  ?~  days  |
  !(aor (local-date offset now) (rear days))
::  +next-event-day: the first event date not yet past, as text, or ''
::
++  next-event-day
  |=  [days=(list @t) offset=@sd now=@da]
  ^-  @t
  =/  today=@t  (local-date offset now)
  =/  ahead=(list @t)  (skim days |=(d=@t (aor today d)))
  ?~(ahead '' i.ahead)
::  +checkin-expected: the people in complete parties who are there
::  that day: walking it or at its social. +checkin-done: those of them
::  with a check-in that day. The day view's percentage is done over
::  expected.
::
++  there-that-day
  |=  [r=reg day=@tas]
  ^-  ?
  (lien people.r |=(p=person |((on-day day p) (social-day day p))))
++  checkin-expected
  |=  [regs=(list reg) day=@tas]
  ^-  @ud
  =/  folk=(list person)
    (zing (turn (skim regs |=(r=reg =(%complete status.r))) |=(r=reg people.r)))
  (lent (skim folk |=(p=person |((on-day day p) (social-day day p)))))
++  checkin-done
  |=  [regs=(list reg) day=@tas]
  ^-  @ud
  =/  folk=(list person)
    (zing (turn (skim regs |=(r=reg =(%complete status.r))) |=(r=reg people.r)))
  (lent (skim folk |=(p=person (~(has by checkins.p) day))))
::  +en-checkin-page: what a pilgrim's check-in link reads. The day is
::  the ship's, or '' when it is not an event day; `over` says the
::  event is behind us; `opens` names the next event date, for the
::  page that says come back then.
::
++  en-checkin-page
  |=  [r=reg day=(unit @tas) over=? opens=@t ok=(list ?)]
  ^-  json
  =/  d=@tas  ?~(day %$ u.day)
  %-  pairs:enjs:format
  :~  ['status' s+status.r]
      ['day' ?~(day s+'' s+u.day)]
      ['over' b+over]
      ['opens' s+opens]
      :-  'people'
      :-  %a
      =/  i=@ud  0
      |-  ^-  (list json)
      ?~  people.r  ~
      =/  c=(unit checkin)  ?~(day ~ (~(get by checkins.i.people.r) d))
      :_  $(people.r t.people.r, i +(i), ok ?~(ok ~ t.ok))
      %-  pairs:enjs:format
      :~  ['i' (en-num i)]
          ['first' s+first.i.people.r]
          ['last' s+last.i.people.r]
          ['checked' [%b ?=(^ c)]]
          ['at' ?~(c ~ (en-time at.u.c))]
          ['signed' b+?~(ok | i.ok)]
          ::  the one weekend answer, so the gate letting people onto
          ::  the motorcoach reads it from the pilgrim's own screen
          ['bus' b+bus.i.people.r]
      ==
  ==
::  +on-day: is this person here that day?
::
++  on-day
  |=  [day=@tas p=person]
  ^-  ?
  ?+  day  |
    %fri  fri.days.p
    %sat  sat.days.p
    %sun  sun.days.p
  ==
::  +mass-day: is this person at Mass that day? Each day has its own.
::
++  mass-day
  |=  [day=@tas p=person]
  ^-  ?
  ?+  day  |
    %fri  mass-fri.p
    %sat  mass-sat.p
    %sun  mass-sun.p
  ==
::  +social-day: the social that day. Sunday has none.
::
++  social-day
  |=  [day=@tas p=person]
  ^-  ?
  ?+  day  |
    %fri  social-fri.p
    %sat  social-sat.p
  ==
::  +put-nth: the party with the person at i replaced
::
++  put-nth
  |=  [i=@ud people=(list person) p=person]
  ^-  (list person)
  ?~  people  ~
  ?:  =(0 i)  [p t.people]
  [i.people $(i (dec i), people t.people)]
::  +with-checkin: one person checked in for a day, or the check-in
::  removed. ~ when the party has no person at i. Idempotent both ways:
::  a check-in that is already there keeps its first at and adds no
::  history line, and removing one that is not there changes nothing.
::
::    The sample names the volunteer `by`, which shadows the map door of
::    that name, so every map call here reaches past it with ^by.
::
++  with-checkin
  |=  [r=reg i=@ud day=@tas by=@t now=@da undo=?]
  ^-  (unit reg)
  ?.  (lth i (lent people.r))  ~
  =/  p=person  (snag i people.r)
  =/  had=(unit checkin)  (~(get ^by checkins.p) day)
  =/  who=@t  (rap 3 first.p ' ' last.p ' ' day ~)
  ?:  undo
    ?~  had  `r
    =/  p2=person  p(checkins (~(del ^by checkins.p) day))
    =/  what=@t  (cat 3 'undid check-in ' who)
    `(note-hist r(people (put-nth i people.r p2)) by what now)
  ?^  had  `r
  =/  p2=person  p(checkins (~(put ^by checkins.p) day [now by]))
  =/  what=@t  (cat 3 'checked in ' who)
  `(note-hist r(people (put-nth i people.r p2)) by what now)
::  +wristband: the answer the volunteer's tap gives. Green when the
::  party is complete and its waiver is in, on paper or by signature.
::  Red carries the reason, which stays on the record.
::
++  wristband
  |=  r=reg
  ^-  (each ~ @t)
  =/  signed=?  |(=(%completed status.waiver.r) =(%paper method.waiver.r))
  ?:  &(=(%complete status.r) signed)  [%& ~]
  ?+  status.r  [%| 'not registered']
    %complete    [%| 'waiver not signed']
    %payment     [%| 'unpaid']
    %assistance  [%| 'awaiting assistance decision']
    %waiver      [%| 'waiver not signed']
    %waitlist    [%| 'on the wait list']
    %cancelled   [%| 'cancelled']
    %draft       [%| 'draft']
  ==
::  +en-roster-person: one person as the check-in app reads them. Every
::  day flag is already narrowed to the day asked for, so the page shows
::  a tag without knowing the day's rules.
::
++  en-roster-person
  |=  [p=person day=@tas i=@ud ok=?]
  ^-  json
  =/  c=(unit checkin)  (~(get by checkins.p) day)
  %-  pairs:enjs:format
  :~  ['i' (en-num i)]
      ['first' s+first.p]
      ['last' s+last.p]
      ['child' b+child.p]
      ['walks' [%b (on-day day p)]]
      ['bus' b+bus.p]
      ['trolley' [%b &(=(%sun day) trolley.p)]]
      ['mass' [%b (mass-day day p)]]
      ['mass_fri' [%b &(=(%fri day) mass-fri.p)]]
      ['holy_hour' [%b &(=(%fri day) holy-hour.p)]]
      ['social' [%b (social-day day p)]]
      ['sun_ten' [%b &(=(%sun day) sun.days.p sun-ten.p)]]
      ['checked' [%b ?=(^ c)]]
      ['at' ?~(c ~ (en-time at.u.c))]
      ['by' ?~(c s+'' s+by.u.c)]
      ::  a signed waiver (+signed-people); the volunteer's screen holds
      ::  back the wristband without one, the ship does not
      ['signed' b+ok]
  ==
::  +en-roster-people: the party in order, each with its index
::
++  en-roster-people
  |=  [people=(list person) day=@tas i=@ud ok=(list ?)]
  ^-  (list json)
  ?~  people  ~
  :-  (en-roster-person i.people day i ?~(ok | i.ok))
  $(people t.people, i +(i), ok ?~(ok ~ t.ok))
::  +en-roster-row: one party as the check-in app reads it. The email is
::  here because a volunteer searches by it; the page never draws it,
::  and the rest of the contact stays off the phone.
::
++  en-roster-row
  |=  [r=reg day=@tas ok=(list ?)]
  ^-  json
  =/  band=(each ~ @t)  (wristband r)
  =/  why=@t  ?:(?=(%| -.band) p.band '')
  %-  pairs:enjs:format
  :~  ['rid' s+id.r]
      ['email' s+email.contact.r]
      ['status' s+status.r]
      ['track' s+track.r]
      ['exempt' b+exempt.r]
      :-  'wristband'
      (pairs:enjs:format ~[['ok' [%b ?=(%& -.band)]] ['why' s+why]])
      ['people' a+(en-roster-people people.r day 0 ok)]
  ==
::  +planned: the day's planned counts. Only a party that will be there
::  plans anything: a wait listed or cancelled one plans nothing. The
::  checked figure counts every person checked in that day, whatever
::  their party's status, because the volunteer saw them.
::
++  planned
  |=  [regs=(list reg) day=@tas]
  ^-  json
  =/  live=(list reg)
    (skim regs |=(r=reg ?=(?(%complete %waiver %payment %assistance) status.r)))
  =/  folk=(list person)  (zing (turn live |=(r=reg people.r)))
  =/  all=(list person)  (zing (turn regs |=(r=reg people.r)))
  =/  many  |=(f=$-(person ?) ^-(json (en-num (lent (skim folk f)))))
  %-  pairs:enjs:format
  :~  ['walk' (many |=(p=person (on-day day p)))]
      ['mass' (many |=(p=person (mass-day day p)))]
      ['holy_hour' (many |=(p=person &(=(%fri day) holy-hour.p)))]
      ['social' (many |=(p=person (social-day day p)))]
      ['bus' (many |=(p=person bus.p))]
      ['trolley' (many |=(p=person &(=(%sun day) trolley.p)))]
      ['sun_ten' (many |=(p=person &(=(%sun day) sun.days.p sun-ten.p)))]
      ['sun_short' (many |=(p=person &(=(%sun day) sun.days.p !sun-ten.p)))]
      ['checked' (en-num (lent (skim all |=(p=person (~(has by checkins.p) day)))))]
  ==
::  +read-reg: the shape ladder. Newest first; anything else is ~.
::
++  lift-person
  |=  o=person-2
  ^-  person
  :*  first.o  last.o  child.o  days.o  sun-ten.o
      social-fri.o  social-sat.o
      mass-fri.o  |  |
      holy-hour.o  bus.o  |
      first-bsc.o  knight-dame.o  volunteer.o  checkins.o
  ==
++  read-reg
  |=  n=*
  ^-  (unit reg)
  =/  v3=(unit stored-reg)  (mole |.(;;(stored-reg n)))
  ?^  v3  `reg.u.v3
  =/  v2=(unit stored-reg-2)  (mole |.(;;(stored-reg-2 n)))
  ?^  v2
    =/  o=reg-2  old.u.v2
    :-  ~
    :*  id.o  status.o  track.o  source.o  created.o  updated.o
        contact.o  org.o  why.o  assistance.o  together.o
        (turn people.o lift-person)
        payment.o  waiver.o  token.o  position.o  notes.o  history.o
        exempt.o  prior.o
    ==
  =/  v1=(unit stored-reg-1)  (mole |.(;;(stored-reg-1 n)))
  ?^  v1
    =/  o=reg-1  old.u.v1
    :-  ~
    :*  id.o  status.o  track.o  source.o  created.o  updated.o
        contact.o  org.o  why.o  assistance.o  together.o
        (turn people.o lift-person)
        payment.o  waiver.o  token.o  position.o  notes.o  history.o
        |  %$
    ==
  ~
::  ==  decoders for a backup: the inverse of +en-reg-full
::
++  de-checkins
  |=  jon=json
  ^-  (each (map @tas checkin) @t)
  ?.  ?=([%o *] jon)  [%& ~]
  (de-checkin-list ~(tap by p.jon) ~)
::  +de-checkin-list: one pair at a time. A stamp that will not read
::  refuses the registration instead of being dropped.
::
++  de-checkin-list
  |=  [raw=(list [k=@t v=json]) acc=(list [@tas checkin])]
  ^-  (each (map @tas checkin) @t)
  ?~  raw  [%& (malt acc)]
  =/  at=(unit @da)  (gt v.i.raw 'at')
  ?~  at  [%| (rap 3 'check-in ' k.i.raw ' has a stamp that will not read' ~)]
  =/  one=[@tas checkin]  [`@tas`k.i.raw [u.at (gs v.i.raw 'by')]]
  (de-checkin-list t.raw [one acc])
++  de-person-full
  |=  jon=json
  ^-  (each person @t)
  =/  ck=(each (map @tas checkin) @t)  (de-checkins (gj jon 'checkins'))
  ?:  ?=(%| -.ck)  [%| p.ck]
  =/  dj=json  (gj jon 'days')
  :-  %&
  :*  (gs jon 'first')
      (gs jon 'last')
      (gb jon 'child')
      [(gb dj 'fri') (gb dj 'sat') (gb dj 'sun')]
      (gb jon 'sun_ten')
      (gb jon 'social_fri')
      (gb jon 'social_sat')
      (gb jon 'mass_fri')
      (gb jon 'mass_sat')
      (gb jon 'mass_sun')
      (gb jon 'holy_hour')
      (gb jon 'bus')
      (gb jon 'trolley')
      (gb jon 'first_bsc')
      (gb jon 'knight_dame')
      (gb jon 'volunteer')
      p.ck
  ==
++  de-people-full
  |=  [raw=(list json) acc=(list person)]
  ^-  (each (list person) @t)
  ?~  raw  [%& (flop acc)]
  =/  got=(each person @t)  (de-person-full i.raw)
  ?:  ?=(%| -.got)  [%| p.got]
  (de-people-full t.raw [p.got acc])
++  de-payment
  |=  jon=json
  ^-  (each payment @t)
  =/  meth=@t  (gs jon 'method')
  ?.  (one-of meth ~['none' 'stripe' 'check' 'cash' 'assistance' 'stub' 'other'])
    [%| (rap 3 'payment method ' meth ' is not one the ship writes' ~)]
  :-  %&
  :*  `@tas`meth
      (fall (gn jon 'amount') 0)
      (fall (gn jon 'gift') 0)
      (gt jon 'at')
      (gs jon 'ref')
      (gb jon 'refunded')
      (gs jon 'note')
  ==
++  de-waiver
  |=  jon=json
  ^-  (each waiver @t)
  =/  meth=@t  (gs jon 'method')
  ::  docusign is not written any more; it is still read, because a
  ::  registration signed that way before the waiver moved into the app
  ::  must not become unreadable
  ?.  (one-of meth ~['none' 'adopt' 'docusign' 'paper' 'stub'])
    [%| (rap 3 'waiver method ' meth ' is not one the ship writes' ~)]
  =/  st=@t  (gs jon 'status')
  ?.  (one-of st ~['none' 'sent' 'completed' 'declined'])
    [%| (rap 3 'waiver status ' st ' is not one the ship writes' ~)]
  [%& [`@tas`meth (gs jon 'envelope') `@tas`st (gt jon 'at')]]
++  de-history
  |=  [raw=(list json) acc=(list step)]
  ^-  (each (list step) @t)
  ?~  raw  [%& (flop acc)]
  =/  at=(unit @da)  (gt i.raw 'at')
  ?~  at  [%| 'a history stamp will not read']
  =/  one=step  [u.at (gs i.raw 'by') (gs i.raw 'what')]
  (de-history t.raw [one acc])
::  +de-reg-full: a registration out of a JSON bundle. It names the id
::  and the field when a value is not one the ship writes, so a broken
::  row refuses the import instead of landing half read.
::
++  de-reg-full
  |=  jon=json
  ^-  (each reg @t)
  ?.  ?=([%o *] jon)  [%| 'a registration must be a JSON object']
  =/  id=@t  (gs jon 'id')
  ?.  (ok-rid id)
    [%| (rap 3 id ': id is not ten lowercase hex digits' ~)]
  =/  st=@t  (gs jon 'status')
  ?.  (one-of st statuses)
    [%| (rap 3 id ': status ' st ' is not a status' ~)]
  =/  tr=@t  (gs jon 'track')
  ?.  (one-of tr ~['full' 'bambino'])
    [%| (rap 3 id ': track ' tr ' is not a track' ~)]
  =/  sr=@t  (gs jon 'source')
  ?.  (one-of sr ~['web' 'admin'])
    [%| (rap 3 id ': source ' sr ' is not a source' ~)]
  =/  pr=@t  (gs jon 'prior')
  ?.  |(=('' pr) (one-of pr statuses))
    [%| (rap 3 id ': prior ' pr ' is not a status' ~)]
  =/  cr=(unit @da)  (gt jon 'created')
  ?~  cr  [%| (rap 3 id ': created will not read' ~)]
  =/  up=(unit @da)  (gt jon 'updated')
  ?~  up  [%| (rap 3 id ': updated will not read' ~)]
  =/  ppl=(each (list person) @t)  (de-people-full (ga jon 'people') ~)
  ?:  ?=(%| -.ppl)  [%| (rap 3 id ': ' p.ppl ~)]
  =/  pay=(each payment @t)  (de-payment (gj jon 'payment'))
  ?:  ?=(%| -.pay)  [%| (rap 3 id ': ' p.pay ~)]
  =/  wv=(each waiver @t)  (de-waiver (gj jon 'waiver'))
  ?:  ?=(%| -.wv)  [%| (rap 3 id ': ' p.wv ~)]
  =/  hist=(each (list step) @t)  (de-history (ga jon 'history') ~)
  ?:  ?=(%| -.hist)  [%| (rap 3 id ': ' p.hist ~)]
  =/  cj=json  (gj jon 'contact')
  :-  %&
  :*  `@ta`id
      `@tas`st
      `@tas`tr
      `@tas`sr
      u.cr
      u.up
      :*  (gs cj 'email')  (gs cj 'phone')  (gs cj 'street')
          (gs cj 'city')  (gs cj 'state')  (gs cj 'zip')
      ==
      (gs jon 'org')
      (gs jon 'why')
      (gb jon 'assistance')
      (gb jon 'together')
      p.ppl
      p.pay
      p.wv
      (gs jon 'token')
      (fall (gn jon 'position') 0)
      (gs jon 'notes')
      p.hist
      (gb jon 'exempt')
      `@tas`pr
  ==
::  ==  csv, for the spreadsheet exports
::
::  +csv-cell: a cell is quoted when it holds a comma, a quote or a
::  newline, and a quote inside it is doubled
::
++  csv-cell
  |=  t=@t
  ^-  @t
  =/  tap=tape  (trip t)
  =/  bad=?  (lien `tape`tap |=(c=@ ?|(=(c ',') =(c '"') =(c 10) =(c 13))))
  ?.  bad  t
  =/  body=tape  (zing (turn `tape`tap |=(c=@ ^-(tape ?:(=(c '"') ~['"' '"'] ~[c])))))
  =/  out=tape  (weld ~['"'] (weld body ~['"']))
  (crip out)
++  csv-row
  |=  cells=(list @t)
  ^-  @t
  ?~  cells  ''
  =/  out=@t  (csv-cell i.cells)
  =/  rest=(list @t)  t.cells
  |-  ^-  @t
  ?~  rest  out
  $(rest t.rest, out (rap 3 out ',' (csv-cell i.rest) ~))
++  csv-doc
  |=  rows=(list @t)
  ^-  @t
  (rap 3 (turn rows |=(r=@t (cat 3 r '\0a'))))
++  yn       |=(b=? ^-(@t ?:(b 'yes' 'no')))
++  num      |=(n=@ud ^-(@t (crip (a-co:co n))))
++  opt-iso  |=(d=(unit @da) ^-(@t ?~(d '' (en-iso u.d))))
::  +dollars: cents as a spreadsheet reads money
::
++  dollars
  |=  cents=@ud
  ^-  @t
  =/  whole=tape  (a-co:co (div cents 100))
  =/  frac=tape   ((d-co:co 2) (mod cents 100))
  (crip "{whole}.{frac}")
++  party-header
  ^-  (list @t)
  :~  'rid'  'status'  'track'  'source'  'created'  'updated'
      'email'  'phone'  'street'  'city'  'state'  'zip'
      'org'  'why'  'assistance'  'exempt'  'position'  'fees'
      'payment_method'  'payment_amount'  'payment_gift'  'payment_at'
      'payment_ref'  'refunded'  'waiver_method'  'waiver_status'
      'waiver_at'  'notes'
  ==
++  person-header
  ^-  (list @t)
  :~  'first'  'last'  'child'  'fri'  'sat'  'sun'  'sun_ten'
      'social_fri'  'social_sat'  'mass_fri'  'mass_sat'  'mass_sun'
      'holy_hour'  'bus'  'trolley'  'first_bsc'  'knight_dame'  'volunteer'
      'checkin_fri'  'checkin_sat'  'checkin_sun'
  ==
++  csv-people-header  ^-((list @t) (weld party-header person-header))
++  csv-regs-header
  ^-  (list @t)
  (weld party-header `(list @t)`~['people' 'walkers' 'history'])
++  party-cells
  |=  [r=reg fees=@ud]
  ^-  (list @t)
  :~  id.r  status.r  track.r  source.r  (en-iso created.r)  (en-iso updated.r)
      email.contact.r  phone.contact.r  street.contact.r  city.contact.r
      state.contact.r  zip.contact.r  org.r  why.r  (yn assistance.r)
      (yn exempt.r)  (num position.r)  (dollars fees)
      method.payment.r  (dollars amount.payment.r)  (dollars gift.payment.r)
      (opt-iso at.payment.r)  ref.payment.r  (yn refunded.payment.r)
      method.waiver.r  status.waiver.r  (opt-iso at.waiver.r)  notes.r
  ==
++  checkin-cell
  |=  [p=person day=@tas]
  ^-  @t
  =/  got=(unit checkin)  (~(get by checkins.p) day)
  ?~  got  ''
  (en-iso at.u.got)
++  person-cells
  |=  p=person
  ^-  (list @t)
  :~  first.p  last.p  (yn child.p)  (yn fri.days.p)  (yn sat.days.p)
      (yn sun.days.p)  (yn sun-ten.p)  (yn social-fri.p)  (yn social-sat.p)
      (yn mass-fri.p)  (yn mass-sat.p)  (yn mass-sun.p)
      (yn holy-hour.p)  (yn bus.p)  (yn trolley.p)  (yn first-bsc.p)
      (yn knight-dame.p)  (yn volunteer.p)
      (checkin-cell p %fri)  (checkin-cell p %sat)  (checkin-cell p %sun)
  ==
::  +hist-cell: the whole history in one cell, each step as at by what
::
++  hist-cell
  |=  h=(list step)
  ^-  @t
  =/  parts=(list @t)  (turn h |=(s=step (rap 3 (en-iso at.s) ' ' by.s ' ' what.s ~)))
  ?~  parts  ''
  =/  out=@t  i.parts
  =/  rest=(list @t)  t.parts
  |-  ^-  @t
  ?~  rest  out
  $(rest t.rest, out (rap 3 out '; ' i.rest ~))
::  +csv-people: one row per person, the party's fields repeated
::
++  csv-people
  |=  [regs=(list reg) s=settings]
  ^-  @t
  =/  rows=(list @t)
    %-  zing
    %+  turn  regs
    |=  r=reg
    ^-  (list @t)
    =/  base=(list @t)  (party-cells r (fees-total s r))
    %+  turn  people.r
    |=  p=person
    ^-  @t
    (csv-row (weld base (person-cells p)))
  (csv-doc [(csv-row csv-people-header) rows])
::  +csv-regs: one row per registration, with the party counts and the
::  whole history
::
++  csv-regs
  |=  [regs=(list reg) s=settings]
  ^-  @t
  =/  rows=(list @t)
    %+  turn  regs
    |=  r=reg
    ^-  @t
    %-  csv-row
    %+  weld  (party-cells r (fees-total s r))
    ^-  (list @t)
    :~  (num (lent people.r))
        (num (walkers track.r people.r))
        (hist-cell history.r)
    ==
  (csv-doc [(csv-row csv-regs-header) rows])
::  ==  pilgrims in spirit
::
::  +signup-mode: what the landing offers. %spirit is for an event that
::  is full with a wait list longer than it can serve: the landing takes
::  intentions and nobody new registers. A registration already made
::  keeps every link it has.
::
++  signup-mode
  |=  sj=json
  ^-  @tas
  ?:(=('spirit' (gs sj 'signup_mode')) %spirit %register)
::  +all-space: nothing in it but spaces, tabs and line breaks
::
++  all-space
  |=  t=@t
  ^-  ?
  (levy (trip t) |=(c=@tD (lte c 32)))
::  +trim-space: without the spaces and line breaks at either end
::
++  trim-space
  |=  t=@t
  ^-  @t
  (crip (flop (lstrip (flop (lstrip (trip t))))))
++  lstrip
  |=  l=tape
  ^-  tape
  ?~  l  ~
  ?:  (lte i.l 32)  $(l t.l)
  l
++  low  |=(t=@t ^-(@t (crip (cass (trip t)))))
::  +de-spirit: the public form. Both fields are required, and text that
::  is only white space is no text.
::
++  de-spirit
  |=  jon=json
  ^-  (each [email=@t text=@t] @t)
  =/  em  (str-field jon 'email' max-email & 'email')
  ?:  ?=(%| -.em)  [%| p.em]
  ?.  (is-email p.em)  [%| 'email: not an email address']
  =/  tx  (str-field jon 'text' max-intent & 'text')
  ?:  ?=(%| -.tx)  [%| p.tx]
  ?:  (all-space p.tx)  [%| 'text: required']
  [%& p.em p.tx]
::  +clean-tags: trimmed, the empty ones dropped, and one of each however
::  it was capitalised: the first spelling stays
::
++  clean-tags
  |=  raw=(list @t)
  ^-  (each (list @t) @t)
  =|  out=(list @t)
  |-  ^-  (each (list @t) @t)
  ?~  raw  [%& (flop out)]
  =/  t=@t  (trim-space i.raw)
  ?:  =('' t)  $(raw t.raw)
  ?:  (over-cap t max-tag)  [%| (rap 3 'tags: over ' (crip (a-co:co max-tag)) ' bytes' ~)]
  ?:  (lien out |=(o=@t =((low o) (low t))))  $(raw t.raw)
  ?:  (gte (lent out) max-tags)  [%| (rap 3 'tags: at most ' (crip (a-co:co max-tags)) ~)]
  $(raw t.raw, out [t out])
++  ok-flag  |=(f=@t ^-(? (one-of f ~['none' 'hidden' 'spam'])))
::  +read-intent: a stored grub, or ~ when it is not one
::
++  read-intent
  |=  n=*
  ^-  (unit intent)
  =/  v1=(unit stored-intent)  (mole |.(;;(stored-intent n)))
  ?~(v1 ~ `intent.u.v1)
++  newest-first
  |=  l=(list intent)
  ^-  (list intent)
  (sort l |=([a=intent b=intent] (gth created.a created.b)))
++  en-intent
  |=  i=intent
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.i]
      ['created' (en-time created.i)]
      ['updated' (en-time updated.i)]
      ['email' s+email.i]
      ['text' s+text.i]
      ['tags' a+(turn tags.i |=(t=@t `json`s+t))]
      ['flag' s+flag.i]
      ['notes' s+notes.i]
  ==
::  +de-intent-full: an intention out of a backup, the inverse of
::  +en-intent
::
++  de-intent-full
  |=  jon=json
  ^-  (each intent @t)
  =/  id=@t  (gs jon 'id')
  ?.  (ok-rid id)  [%| (rap 3 'intents: ' id ': id is not ten lowercase hex digits' ~)]
  =/  made=(unit @da)  (gt jon 'created')
  ?~  made  [%| (rap 3 'intents: ' id ': created is not a time' ~)]
  =/  tg  (clean-tags (strings (ga jon 'tags')))
  ?:  ?=(%| -.tg)  [%| (rap 3 'intents: ' id ': ' p.tg ~)]
  =/  f=@t  (gs jon 'flag')
  :-  %&
  :*  `@ta`id
      u.made
      (fall (gt jon 'updated') u.made)
      (gs jon 'email')
      (gs jon 'text')
      p.tg
      ?:(&((ok-flag f) !=('' f)) `@tas`f %none)
      (gs jon 'notes')
  ==
++  de-intents-full
  |=  [raw=(list json) acc=(list intent)]
  ^-  (each (list intent) @t)
  ?~  raw  [%& (flop acc)]
  =/  got=(each intent @t)  (de-intent-full i.raw)
  ?:  ?=(%| -.got)  [%| p.got]
  (de-intents-full t.raw [p.got acc])
::  +safe-cell: a cell a spreadsheet will not run. The intentions come
::  off a public form, and a cell opening with = + - or @ is a formula
::  to Excel and Sheets; a leading apostrophe makes it text.
::
++  safe-cell
  |=  t=@t
  ^-  @t
  ?:  =('' t)  t
  ?.  (one-of `@t`(end [3 1] t) ~['=' '+' '-' '@' '\09' '\0d'])  t
  (cat 3 '\'' t)
++  join-tags
  |=  l=(list @t)
  ^-  @t
  ?~  l  ''
  (rap 3 [i.l (turn t.l |=(t=@t (cat 3 '; ' t)))])
++  csv-intents
  |=  l=(list intent)
  ^-  @t
  =/  rows=(list @t)
    %+  turn  (newest-first l)
    |=  i=intent
    %-  csv-row
    :~  id.i  (en-iso created.i)  (safe-cell email.i)  (safe-cell text.i)
        (safe-cell (join-tags tags.i))  flag.i  (safe-cell notes.i)
    ==
  (csv-doc [(csv-row ~['id' 'created' 'email' 'intention' 'tags' 'flag' 'notes']) rows])
::  ==  the bundle: the whole data set, readable or jammed
::
++  en-bundle
  |=  b=bundle
  ^-  json
  %-  pairs:enjs:format
  %+  weld
    ^-  (list [@t json])
    :~  ['version' (en-num 3)]
        ['regs' a+(turn regs.b en-reg-full)]
        ['settings' settings.b]
        ['copy' copy.b]
        ['counts' counts.b]
    ==
  %+  weld
    ^-  (list [@t json])
    ?~  intents.b  ~
    ~[['intents' a+(turn u.intents.b en-intent)]]
  ^-  (list [@t json])
  ?~  sigs.b  ~
  ~[['sigs' (pairs:enjs:format (turn u.sigs.b |=([k=@ta v=json] [`@t`k v])))]]
++  de-regs-full
  |=  [raw=(list json) acc=(list reg)]
  ^-  (each (list reg) @t)
  ?~  raw  [%& (flop acc)]
  =/  got=(each reg @t)  (de-reg-full i.raw)
  ?:  ?=(%| -.got)  [%| (rap 3 'regs: ' p.got ~)]
  (de-regs-full t.raw [p.got acc])
::  +doc-ok: a bundle's document is either absent or an object. A
::  present one of any other shape is refused, because writing it
::  would put a JSON null where a document belongs.
::
++  doc-ok
  |=  [jon=json k=@t]
  ^-  ?
  ?.  (has-key jon k)  &
  =/  v=json  (gj jon k)
  ?=([%o *] v)
::  +de-bundle-why: a bundle out of JSON, or what was wrong with it
::
++  de-bundle-why
  |=  jon=json
  ^-  (each bundle @t)
  ?.  ?=([%o *] jon)  [%| 'bundle: a JSON object is required']
  ?.  (has-key jon 'regs')  [%| 'bundle: regs is missing']
  ?.  (doc-ok jon 'settings')  [%| 'bundle: settings is not an object']
  ?.  (doc-ok jon 'copy')  [%| 'bundle: copy is not an object']
  ?.  (doc-ok jon 'counts')  [%| 'bundle: counts is not an object']
  =/  got  (de-regs-full (ga jon 'regs') ~)
  ?:  ?=(%| -.got)  [%| p.got]
  ::  a bundle from before the intentions has no key for them, and reads
  ::  as ~ so a restore leaves the ship's own alone
  =/  ins=(each (unit (list intent)) @t)
    ?.  (has-key jon 'intents')  [%& ~]
    ?.  ?=([%a *] (gj jon 'intents'))  [%| 'bundle: intents is not an array']
    =/  di  (de-intents-full (ga jon 'intents') ~)
    ?:(?=(%| -.di) [%| p.di] [%& `p.di])
  ?:  ?=(%| -.ins)  [%| p.ins]
  ::  the signatures the same way: no key, and /sigs is left alone
  =/  sj=json  (gj jon 'sigs')
  =/  sgs=(each (unit (list [@ta json])) @t)
    ?.  (has-key jon 'sigs')  [%& ~]
    ?.  ?=([%o *] sj)  [%| 'bundle: sigs is not an object']
    =/  l=(list [k=@t v=json])  ~(tap by p.sj)
    ?:  (lien l |=([k=@t v=json] |(!(ok-rid k) !?=([%a *] v))))
      [%| 'bundle: sigs holds something other than a party\'s records']
    [%& `(turn l |=([k=@t v=json] [`@ta`k v]))]
  ?:  ?=(%| -.sgs)  [%| p.sgs]
  [%& [%3 p.got (gj jon 'settings') (gj jon 'copy') (gj jon 'counts') p.ins p.sgs]]
++  de-bundle
  |=  jon=json
  ^-  (unit bundle)
  =/  got  (de-bundle-why jon)
  ?:(?=(%| -.got) ~ `p.got)
++  jam-bundle  |=(b=bundle ^-(@ (jam b)))
::  +cue-bundle: a jam from a file. A truncated or foreign atom answers
::  ~ instead of crashing the fiber that read it.
::
++  cue-bundle
  |=  a=@
  ^-  (unit bundle)
  =/  n=(unit *)  (mole |.((cue a)))
  ?~  n  ~
  =/  b3=(unit bundle)  (mole |.(;;(bundle u.n)))
  ?^  b3  b3
  ::  a jam from before the signatures: the same bundle, holding none
  =/  b2=(unit bundle-2)  (mole |.(;;(bundle-2 u.n)))
  ?^  b2  `[%3 regs.u.b2 settings.u.b2 copy.u.b2 counts.u.b2 intents.u.b2 ~]
  ::  a jam from before the intentions: the same bundle, holding none
  =/  b1=(unit bundle-1)  (mole |.(;;(bundle-1 u.n)))
  ?~  b1  ~
  `[%3 regs.u.b1 settings.u.b1 copy.u.b1 counts.u.b1 ~ ~]
::  ==  helpers
::
::  +ring: append to a JSON array and keep the last max entries
::
++  ring
  |=  [log=json entry=json max=@ud]
  ^-  json
  =/  cur=(list json)  ?:(?=([%a *] log) p.log ~)
  =/  all=(list json)  (snoc cur entry)
  =/  n=@ud  (lent all)
  [%a ?:((gth n max) (slag (sub n max) all) all)]
::  +replace: every pat in hay becomes rep
::
++  replace
  |=  [hay=tape pat=tape rep=tape]
  ^-  tape
  ?~  pat  hay
  |-  ^-  tape
  =/  at=(unit @ud)  (find pat hay)
  ?~  at  hay
  %+  weld  (scag u.at hay)
  %+  weld  rep
  $(hay (slag (add u.at (lent pat)) hay))
::  +fill: a template's {{key}} placeholders, filled
::
++  fill
  |=  [tpl=@t vars=(list [k=@t v=@t])]
  ^-  @t
  =/  out=tape  (trip tpl)
  |-  ^-  @t
  ?~  vars  (crip out)
  =/  key=tape  (weld (trip '{{') (weld (trip k.i.vars) (trip '}}')))
  $(vars t.vars, out (replace out key (trip v.i.vars)))
::  +secret-key: a settings key whose value is a secret
::
::  Every secret this app stores is named either `secret` or `*_key`,
::  which is what this arm matches. A provider added later whose token
::  is named otherwise must be named here too, before it is ever
::  written: an unnamed secret is exported and displayed in the clear.
::
++  secret-key
  |=  k=@t
  ^-  ?
  ?:  =('secret' k)  &
  =/  tap=tape  (trip k)
  =/  n=@ud  (lent tap)
  &((gte n 4) =("_key" (slag (sub n 4) tap)))
::  +mask: every secret string in a settings document becomes ****,
::  an empty one stays empty so the page can tell unset from set
::
++  mask
  |=  jon=json
  ^-  json
  ?.  ?=([%o *] jon)  jon
  :-  %o
  %-  ~(urn by p.jon)
  |=  [k=@t v=json]
  ^-  json
  ?:  &((secret-key k) ?=([%s *] v))  ?:(=('' p.v) v s+'****')
  (mask v)
::  +unmask: a masked value coming back on a PUT keeps the stored one
::
++  unmask
  |=  [new=json old=json]
  ^-  json
  ?.  ?=([%o *] new)  new
  :-  %o
  %-  ~(urn by p.new)
  |=  [k=@t v=json]
  ^-  json
  =/  was=json  (gj old k)
  ?:  ?=([%s *] v)  ?:(=('****' p.v) was v)
  (unmask v was)
::  +status-json: what the public page reads: the copy, the counts, the
::  caps, the fees, the window and the mode. `owner` is true only for
::  the ship's owner, so the page knows whether to offer edit mode.
::
++  status-json
  |=  [s=settings sj=json cj=json c=counts now=@da owner=?]
  ^-  json
  %-  pairs:enjs:format
  :~  ['copy' cj]
      :-  'counts'
      %-  pairs:enjs:format
      :~  ['full' (en-num full.c)]  ['bambino' (en-num bambino.c)]
          ['social_fri' (en-num social-fri.c)]  ['social_sat' (en-num social-sat.c)]
          ['late' (en-num late.c)]  ['waitlist' (en-num waitlist.c)]
      ==
      :-  'caps'
      %-  pairs:enjs:format
      :~  ['full' (en-num full.caps.s)]  ['bambino' (en-num bambino.caps.s)]
          ['social_fri' (en-num social-fri.caps.s)]  ['social_sat' (en-num social-sat.caps.s)]
          ['late_adds' (en-num late.caps.s)]  ['party' (en-num max-party)]
      ==
      :-  'fees'
      %-  pairs:enjs:format
      :~  ['full' (en-num full.fees.s)]  ['bambino' (en-num bambino.fees.s)]
          ['suggested_full' (en-num suggested.fees.s)]
      ==
      ['open' b+(window-open s now)]
      ['changes_open' b+(changes-open s now)]
      ::  what the landing offers: 'register', or 'spirit' when the event
      ::  is full and the landing takes intentions instead
      ['signup' s+(signup-mode sj)]
      ::  the same fact the counts already tell: the page offers the wait
      ::  list rather than a place, per track
      :-  'at_capacity'
      %-  pairs:enjs:format
      :~  ['full' b+full.at-capacity.s]  ['bambino' b+bambino.at-capacity.s]
      ==
      ['window' (gj sj 'window')]
      ['event' (gj sj 'event')]
      ['orgs' (gj sj 'orgs')]
      ['mode' s+mode.s]
      ['now' (en-time now)]
      ['owner' b+owner]
      ::  the fingerprint of the terms as they stand, so the page can send
      ::  back which words the pilgrim was actually shown
      ['waiver_hash' s+(hash-text (gs cj 'waiver.text'))]
  ==
::  ==  the starter documents
::
++  starter-settings
  ^-  json
  %-  pairs:enjs:format
  :~  :-  'event'
      %-  pairs:enjs:format
      :~  ['name' s+'Baby Steps Camino 2026']
          ['days' a+~[s+'2026-12-04' s+'2026-12-05' s+'2026-12-06']]
          ['utc_offset_hours' n+'-5']
      ==
      :-  'fees'
      %-  pairs:enjs:format
      :~  ['full' (en-num 7.500)]  ['bambino' (en-num 2.500)]
          ['suggested_full' (en-num 15.000)]
      ==
      :-  'caps'
      %-  pairs:enjs:format
      :~  ['full' (en-num 325)]  ['bambino' (en-num 25)]  ['social_fri' (en-num 300)]
          ['social_sat' (en-num 200)]  ['late_adds' (en-num 50)]
      ==
      ['hold_hours' (en-num 48)]
      :-  'window'
      %-  pairs:enjs:format
      :~  ['open' s+'2026-10-01T04:00:00Z']
          ['close' s+'2026-12-03T05:00:00Z']
          ['change_cutoff' s+'2026-12-04T05:00:00Z']
      ==
      ['orgs' a+~[s+'Order of Malta']]
      ['public_url' s+'https://register.babystepscamino.com']
      ['mail' (pairs:enjs:format ~[['from' s+'Baby Steps Camino <register@babystepscamino.com>'] ['resend_key' s+'']])]
      ['stripe' (pairs:enjs:format ~[['secret_key' s+'']])]
      ['providers' (pairs:enjs:format ~[['mode' s+'stub']])]
  ==
::  +starter-copy: every string a pilgrim reads, at its default. An
::  organizer edits any of them on the page itself. A string may carry
::  [text](https://host/path), which the page renders as a link.
::
++  starter-copy
  ^-  json
  %-  pairs:enjs:format
  :~  ['landing.title' s+'Register for the Baby Steps Camino']
      ['landing.intro' s+'Three days of beach walking, prayer and fellowship from Jacksonville Beach to the Shrine of Our Lady of La Leche in St. Augustine, December 4 to 6, 2026. The full schedule, parking and what to bring are on [babystepscamino.com](https://babystepscamino.com/schedule-1).']
      ['landing.meter' s+'{{percent}}% of the full Camino is taken']
      ['landing.meter.hurry' s+'Spots are going fast.']
      ['landing.full.title' s+'The full Camino']
      ['landing.full.blurb' s+'Friday, Saturday and Sunday, December 4 to 6. About 10 miles a day along the beach, with Mass, a Holy Hour, and a social each afternoon. Walk all three days or any of them.']
      ['landing.full.who' s+'For anyone walking on Friday or Saturday, and for the 10 miles on Sunday.']
      ['landing.full.fee' s+'$75 per person, adults and children alike.']
      ['landing.full.button' s+'Register for the full Camino']
      ['landing.bambino.title' s+'The Bambino Camino']
      ['landing.bambino.blurb' s+'Sunday only: the last 2.5 miles from Vilano Beach to the Shrine of Our Lady of La Leche, walking from 11am after prayer.']
      ['landing.bambino.who' s+'Made for young children, grandparents and anyone who wants to finish the walk with us.']
      ['landing.bambino.fee' s+'$25 per person.']
      ['landing.bambino.button' s+'Register for the Bambino Camino']
      ['landing.choose' s+'Not sure? If you will walk on Friday or Saturday at all, choose the full Camino. On Sunday every full-Camino pilgrim may choose the 10 miles or the last 2.5.']
      ['landing.soldout' s+'This track is full. You can join the wait list and we will email you if a spot opens.']
      ['landing.waitlist.button' s+'Join the wait list']
      ['landing.closed' s+'Registration is closed. Contact us at register@babystepscamino.com with any questions.']
      ['landing.notyet' s+'Registration opens {{opens}}. Come back then, or contact us at register@babystepscamino.com with any questions.']
      ::  the landing when the signup mode is spirit: the event is full
      ['spirit.title' s+'Walk with us as a pilgrim in spirit']
      ['spirit.intro' s+'The Baby Steps Camino is full this year, and the wait list is longer than we can serve. You can still walk with us in spirit. Leave an intention: something you would like the pilgrims to pray for along the way, or something you will be praying for yourself while we walk, December 4 to 6.']
      ['spirit.text.label' s+'Your intention']
      ['spirit.text.help' s+'Only the organizers see what you write here.']
      ['spirit.email.label' s+'Your email']
      ['spirit.email.help' s+'We use it only to write to you about your intention.']
      ['spirit.button' s+'Send my intention']
      ['spirit.done.title' s+'Thank you']
      ['spirit.done.body' s+'Your intention has reached us, and we will carry it with us on the walk.']
      ['spirit.another' s+'Send another intention']
      ['spirit.error' s+'That did not go through. Check both boxes and try again.']
      ['form.title' s+'Your registration']
      ['form.people.title' s+'Who is coming?']
      ['form.people.help' s+'Add everyone you are registering, children included. You will sign the waiver and pay for the whole party.']
      ['form.you' s+'You']
      ['form.you.lower' s+'you']
      ['form.person' s+'Person {{n}}']
      ['form.first' s+'First name']
      ['form.last' s+'Last name']
      ['form.child' s+'Under 18']
      ['form.add_person' s+'Add another person']
      ['form.remove_person' s+'Remove {{name}}']
      ['form.weekend' s+'{{name}}\'s itinerary']
      ['form.weekend.you' s+'Your itinerary']
      ['form.same_weekend' s+'Same itinerary as {{first}}']
      ['form.own_weekend' s+'A different itinerary']
      ['form.days' s+'Walking']
      ['form.fri' s+'Friday, December 4: 10 miles, Jacksonville Beach to Mickler\'s Landing']
      ['form.sat' s+'Saturday, December 5: 10 miles, Mickler\'s Landing to GTM Reserve']
      ['form.sun' s+'Sunday, December 6: to the Shrine in St. Augustine']
      ['form.sun.ten' s+'10 miles from GTM Reserve']
      ['form.sun.short' s+'The last 2.5 miles from Vilano Beach (the Bambino route)']
      ['form.sun.bambino' s+'Sunday, December 6: the last 2.5 miles from Vilano Beach to the Shrine, 11am']
      ['form.friday.title' s+'Friday']
      ['form.friday.closed' s+'Check Friday to see Friday\'s events']
      ['form.mass_fri' s+'8:00am Mass at St. Paul\'s, Jacksonville Beach']
      ['form.mass_sat' s+'8:00am Mass at Our Lady Star of the Sea, Ponte Vedra Beach']
      ['form.mass_sun' s+'Mass at the Cathedral Basilica of St. Augustine']
      ['form.sunday.title' s+'Sunday']
      ['form.sunday.closed' s+'Check Sunday to see Sunday\'s events']
      ['form.trolley' s+'Needs a seat on the Sunday trolley: the Shrine to Mass at the Cathedral and back to the Shrine']
      ['form.holy_hour' s+'Holy Hour: Adoration and Benediction, 1:50pm']
      ['form.social_fri' s+'Pilgrim social at [Ajua Mexican Kitchen](https://ajuajax.com/), 3pm']
      ['form.social_fri.short' s+'Ajua']
      ['form.saturday.title' s+'Saturday']
      ['form.saturday.closed' s+'Check Saturday to see Saturday\'s events']
      ['form.social_sat' s+'Pilgrim social at [Pusser\'s](https://pusserspvb.com/), 3pm']
      ['form.social_sat.short' s+'Pusser\'s']
      ['form.social_soldout' s+'(sold out)']
      ['form.around.title' s+'Getting around']
      ['form.bus' s+'Needs a seat on the motorcoach (back to the start each day; to the start on Sunday)']
      ['form.about' s+'About {{name}}']
      ['form.about.you' s+'About you']
      ['form.first_bsc' s+'This is {{name}}\'s first Baby Steps Camino']
      ['form.first_bsc.you' s+'This is my first Baby Steps Camino']
      ['form.knight_dame' s+'Knight or Dame of the Order of Malta']
      ['form.volunteer' s+'Volunteering at the event']
      ['form.contact.title' s+'How do we reach you?']
      ['form.contact.help' s+'Your confirmation, your link to make changes, and any news about the weekend go here.']
      ['form.email' s+'Email']
      ['form.phone' s+'Mobile phone']
      ['form.street' s+'Street address']
      ['form.city' s+'City']
      ['form.state' s+'State']
      ['form.zip' s+'ZIP']
      ['form.address.help' s+'Street, city, state and ZIP. We like to know how far our pilgrims travel.']
      ['form.org' s+'Parish, school or group (optional)']
      ['form.org.help' s+'If you are coming with others, name the group so we can keep you together in the counts.']
      ['form.why' s+'Why are you walking?']
      ['form.why.help' s+'A sentence or two is plenty. The organizers read every answer.']
      ['form.assistance' s+'I would like to be considered for financial assistance']
      ['form.assistance.help' s+'Not all requests can be accepted. You are not registered until payment is made or assistance is approved.']
      ['form.fees.title' s+'What it costs']
      ['form.fees.line' s+'{{name}} · {{what}}']
      ['form.fees.full' s+'full Camino']
      ['form.fees.bambino' s+'Bambino Camino']
      ['form.fees.child' s+'under 18']
      ['form.fees.total' s+'Total']
      ['form.fees.nonrefundable' s+'The registration fee is non-refundable. The full cost of a pilgrim\'s weekend is about $150; at payment you can choose to cover it.']
      ['form.submit' s+'Continue to the waiver']
      ['form.submit.waitlist' s+'Join the wait list']
      ['form.submit.room' s+'There is room on the {{track}} right now.']
      ['form.submit.full' s+'The {{track}} is full at the moment, so this registration joins the wait list.']
      ['track.full' s+'full Camino']
      ['track.bambino' s+'Bambino Camino']
      ['form.saving' s+'Saved']
      ['form.error.duplicate' s+'There is already a registration under this email. Use the link in your confirmation email to change it, or request the link again below.']
      ['form.resend' s+'Email me my registration link']
      ['form.resend.done' s+'If that address has a registration, the link is on its way.']
      ['next.waiver.title' s+'Sign the waiver']
      ['next.waiver.body' s+'Every pilgrim signs a liability waiver before walking. You sign once, for yourself and for everyone in your party: {{names}}.']
      ['next.payment.title' s+'Pay the registration fee']
      ['next.payment.body' s+'Your {{spots}} are held. Registration fee for {{names}}: {{total}}.']
      ['next.payment.body.one' s+'Your spot is held. Registration fee for {{names}}: {{total}}.']
      ['next.payment.spots' s+'{{n}} spots']
      ['next.payment.button' s+'Pay {{total}}']
      ['next.payment.choose' s+'How much would you like to pay?']
      ['next.payment.minimum' s+'The registration fee: {{total}}']
      ['next.payment.suggested' s+'The full cost of one pilgrim\'s weekend: {{total}}. The fee covers only part of it.']
      ['next.payment.custom' s+'Another amount']
      ['next.payment.custom_help' s+'Anything above the registration fee is recorded as a gift to the Baby Steps Camino.']
      ['next.payment.too_low' s+'The amount cannot be less than the registration fee.']
      ['next.payment.card' s+'The next page is Stripe\'s, where you type your card. We never see your card number.']
      ['next.payment.assist' s+'I would like to apply for financial assistance']
      ['next.payment.assist_help' s+'Instead of paying now. The organizers read every request. Not all of them can be accepted, and you are not registered until assistance is approved.']
      ['next.payment.assist_button' s+'Ask for financial assistance']
      ['next.assistance.title' s+'Your request is with the organizers']
      ['next.assistance.body' s+'Your waiver is signed. The organizers read every request for assistance, and we will email you as soon as yours is decided.']
      ['next.lapsed' s+'Your spots were held for 48 hours and that time has passed. You can still go on. If the track filled in the meantime we will offer you the wait list.']
      ['next.waitlist.title' s+'You are on the wait list']
      ['next.waitlist.body' s+'You are number {{position}} on the wait list for the {{track}}. We email as soon as a spot opens; in past years many have.']
      ['next.complete.title' s+'You are registered']
      ['next.complete.body' s+'See you on the beach, {{first}}. A confirmation is on its way to {{email}} with your link to change or cancel. Your weekend: {{summary}}']
      ['next.cancelled.title' s+'This registration is cancelled']
      ['next.cancelled.body' s+'Nothing is held for your party any more. If that was a mistake, you can register again from the start.']
      ['next.draft.title' s+'Your registration is not finished']
      ['next.draft.body' s+'Nothing is held until you sign the waiver. Open the link in your email to pick up where you left off.']
      ['manage.title' s+'Your registration']
      ['manage.line' s+'Registered {{created}}. Change anything below until {{cutoff}}, or cancel for the whole party.']
      ['manage.save' s+'Save changes']
      ['manage.cancel' s+'Cancel the whole registration']
      ['manage.cancel.confirm' s+'Cancel this registration for everyone in the party? Your spots are released and this cannot be undone.']
      ['manage.closed' s+'Changes are closed. Contact us at register@babystepscamino.com.']
      ['waiver.title' s+'Order of Malta "Baby Steps Camino" Release, Waiver, Indemnification and Assumption of Risk Agreement']
      ['waiver.intro' s+'Please read this in full. You are agreeing for yourself and for everyone in your party: {{names}}.']
      ['waiver.text' starter-waiver]
      ['waiver.agree' s+'I have read and agree to the terms above, for myself and for everyone in my party.']
      ['waiver.adopt' s+'Adopt and sign']
      ['waiver.scroll' s+'Read to the end to continue.']
      ['waiver.close' s+'Close']
      ['waiver.open' s+'Read and sign the agreement']
      ['waiver.stale' s+'The terms changed while you were reading. Reload the page and read them again.']
      ['manage.full' s+'The {{track}} is full, so nobody can be added to this registration. Write to us and we will see what we can do.']
      ['manage.closes_in' s+'Registration closes in {{days}} days.']
      ['manage.closes_tomorrow' s+'Registration closes tomorrow.']
      ['manage.closes_today' s+'Registration closes today.']
      ['manage.closed_already' s+'Registration has closed. You can still change this registration until {{cutoff}}.']
      ['manage.pay_more' s+'Your changes raise the fee by {{diff}}. Pay the difference to keep them.']
      ['stub.banner' s+'Rehearsal mode: signing and payment complete themselves and no email is sent.']
      ['checkin.title' s+'Check in']
      ['checkin.early' s+'Check-in for {{day}} opens on {{date}}. Come back then.']
      ['checkin.over' s+'The Camino is over for this year. Thank you for walking with us.']
      ['checkin.gone' s+'This registration is no longer active. Please see the organizers at the start.']
      ['checkin.solo.body' s+'Welcome, {{first}}. Press the button and a volunteer will give you your wristband.']
      ['checkin.solo.button' s+'I\'m here']
      ['checkin.group.body' s+'Welcome. Tick everyone who is here today, then press the button. Someone who arrives later can use this link again.']
      ['checkin.group.button' s+'Check us in']
      ['checkin.done' s+'You\'re checked in. A volunteer at the start has your wristband.']
      ['checkin.done.some' s+'{{names}} checked in. Anyone else can use this link when they arrive.']
      ['checkin.nobody' s+'Tick at least one person.']
      ['checkin.slow' s+'That is taking longer than it should. Press the button again, or show this screen to a volunteer at the start.']
      ::  each name on the check-in page carries its waiver, so the
      ::  volunteers at the start can send anyone unsigned to the paper
      ::  table. Signing is offered there, never required.
      ['checkin.waiver.yes' s+'Waiver signed']
      ['checkin.waiver.no' s+'Waiver not signed']
      ['checkin.unsigned' s+'Waiver not signed yet? Sign it now on this phone, or on paper at the waiver table.']
      ['checkin.sign' s+'Sign the waiver now']
      ::  the day in the page's title, so a screenshot from another day
      ::  does not pass at the gate, and each name's bus seat
      ['checkin.title.day' s+'Check in for {{day}}']
      ['checkin.done.title' s+'Checked in for {{day}}']
      ['checkin.bus.yes' s+'Bus seat']
      ['checkin.bus.no' s+'No bus seat']
      ::  the gate lets people in from this screen
      ['checkin.door' s+'Present this check-in screen at the door.']
      ['email.confirmation.subject' s+'You are registered for the {{event}}']
      :-  'email.confirmation.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, you are registered for the {{track}}, and your'
          ' registration fee of {{total}} has been received.'
          nl  nl
          'Keep this link. It is how you change your answers, add or'
          ' remove somebody, or cancel, and on each morning of the walk it'
          ' is how you check in:'
          nl  nl
          '{{link}}'
          nl  nl
          'See you on the beach.'
      ==
      ['email.manage.subject' s+'Your Baby Steps Camino registration link']
      :-  'email.manage.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, here is the link to your Baby Steps Camino'
          ' registration. Use it to see what you signed up for, change it,'
          ' or cancel:'
          nl  nl
          '{{link}}'
          nl  nl
          'This link is private. Anybody who has it can change your'
          ' registration, so please do not post it anywhere.'
      ==
      ['email.waitlist.subject' s+'You are on the Baby Steps Camino wait list']
      :-  'email.waitlist.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, the {{track}} is full at the moment, so your'
          ' registration is on the wait list. You are number {{position}}.'
          nl  nl
          'Nothing is owed yet. If a spot opens we will email you and'
          ' hold it for 48 hours. In past years many have.'
          nl  nl
          'You can see your place, or give it up, here:'
          nl  nl
          '{{link}}'
      ==
      ['email.promoted.subject' s+'A spot opened for you on the Baby Steps Camino']
      :-  'email.promoted.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, a spot has opened on the {{track}} and it is yours.'
          nl  nl
          'Sign the agreement and pay the {{total}} registration fee'
          ' within 48 hours to keep it:'
          nl  nl
          '{{link}}'
          nl  nl
          'After that the spot goes to the next person on the list.'
      ==
      ['email.assistance_approved.subject' s+'Your Baby Steps Camino registration is complete']
      :-  'email.assistance_approved.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, your request for financial assistance has been'
          ' approved and you are registered for the {{track}}. There is'
          ' nothing further to pay.'
          nl  nl
          'Your registration, and your check-in link on each morning of'
          ' the walk, are here:'
          nl  nl
          '{{link}}'
          nl  nl
          'See you on the beach.'
      ==
      ['email.assistance_declined.subject' s+'About your Baby Steps Camino registration']
      :-  'email.assistance_declined.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, we are sorry: we were not able to approve financial'
          ' assistance this time. There are more requests than we can'
          ' meet.'
          nl  nl
          'Your spot is still held. To keep it, pay the {{total}}'
          ' registration fee here:'
          nl  nl
          '{{link}}'
          nl  nl
          'If that is not possible, please write to us rather than let it'
          ' go.'
      ==
      ['email.reminder.subject' s+'Finish your Baby Steps Camino registration']
      :-  'email.reminder.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, your Baby Steps Camino registration is not'
          ' finished, and your spot is held only for a while.'
          nl  nl
          'Pick up where you left off:'
          nl  nl
          '{{link}}'
      ==
      ::  the one email a pilgrim in spirit gets. It never repeats the
      ::  intention: anybody can type any address into the form, and an
      ::  email that carried their words would let them mail anything to
      ::  anyone under the event's name.
      ['email.spirit.subject' s+'Your intention for the {{event}}']
      :-  'email.spirit.body'
      :-  %s
      %+  rap  3
      :~
          'Thank you for joining the {{event}} as a pilgrim in spirit.'
          ' Your intention has reached us, and we will carry it with us'
          ' on the walk, December 4 to 6.'
      ==
      ['email.cancelled.subject' s+'Your Baby Steps Camino registration was cancelled']
      :-  'email.cancelled.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, your Baby Steps Camino registration has been'
          ' cancelled and your spot has gone back to the list. Nothing'
          ' further is owed.'
          nl  nl
          'If that was not what you meant, or if you change your mind,'
          ' you can register again at {{site}}'
      ==
      ['email.checkin.subject' s+'Check in for {{day}}\'s walk']
      :-  'email.checkin.body'
      :-  %s
      %+  rap  3
      :~
          'Good morning, {{first}}. Today is {{day}} of the {{event}}.'
          nl  nl
          'When you reach the start, open this link and check in. A'
          ' volunteer will give you your wristband:'
          nl  nl
          '{{link}}'
          nl  nl
          'Anyone walking with you is checked in from the same link.'
      ==
      ::  added to the morning's body by the ship, only for a party with
      ::  someone still to sign
      ['email.checkin.sign_line' s+'Still to sign the waiver: {{missing}}. Please sign before you come: {{sign_link}}']
      ['email.sign.subject' s+'Please sign the Baby Steps Camino waiver before Friday']
      :-  'email.sign.body'
      :-  %s
      %+  rap  3
      :~
          '{{first}}, this year every walker signs the waiver for'
          ' themselves, and a child needs both parents or guardians to'
          ' sign for them. Still to sign in your party: {{missing}}.'
          nl  nl
          'Each of you can sign on a phone here. Forward the link to'
          ' the others in your party so they can sign too:'
          nl  nl
          '{{sign_link}}'
          nl  nl
          'It takes a minute. Anyone who has not signed by the start'
          ' can sign a paper copy at check-in.'
      ==
      ::  the signing page, #sign/<rid>/<sign token>
      ['sign.title' s+'Sign the waiver']
      ['sign.intro' s+'Every walker signs the waiver for themselves. A child needs both parents or guardians to sign for them.']
      ['sign.status' s+'Waivers: {{signed}} of {{total}} signed']
      ['sign.button' s+'Sign the waivers']
      ['sign.signed' s+'Signed']
      ['sign.sign' s+'Sign']
      ['sign.guardians' s+'{{n}} of 2 guardians']
      ['sign.share' s+'Send this page to the others in your party']
      ['sign.copied' s+'Link copied']
      ['sign.pdf' s+'Open the waiver as a PDF']
      ['sign.for' s+'Signing for {{name}}']
      ['sign.printed' s+'Printed name']
      ['sign.minor' s+'Minor\'s name']
      ['sign.date' s+'Date']
      ['sign.pad' s+'Sign in the box with your finger or mouse']
      ['sign.clear' s+'Clear']
      ['sign.consent' s+'I agree to sign this agreement electronically, and my drawn signature has the same effect as my handwritten one.']
      ['sign.submit' s+'Sign']
      ['sign.back' s+'Back']
      ['sign.who' s+'Who is signing for {{child}}?']
      ['sign.someone' s+'Someone else']
      ['sign.already' s+'Signed so far: {{names}}. The other parent or guardian signs next.']
      ['sign.sole' s+'Only one parent or guardian? Bring the paper waiver to check-in and speak to an organizer.']
      ['sign.done' s+'Everyone in your party has signed. Thank you.']
      ['sign.need' s+'Draw your signature, type your name and tick the box.']
  ==
::  +with-starter: a stored copy document with the strings a release
::  added filled in from the starter.
::
::  The document is laid down once, on the first load, and never laid
::  again, so a ship that has run an older release keeps its own copy for
::  ever. A string a release adds would be missing there, and the page
::  draws a missing string as its own key. A string somebody edited is
::  never touched: the stored value always wins.
::
++  with-starter
  |=  cur=json
  ^-  json
  =/  base=json  starter-copy
  ?.  ?=([%o *] base)  cur
  ?.  ?=([%o *] cur)  base
  ::  every key the code still uses, carrying the stored value wherever
  ::  there is one: an organizer's edits always win, and a string a
  ::  release adds arrives at its default.
  ::
  ::  A key the code has RETIRED is dropped rather than carried for ever.
  ::  Nothing renders it, so nobody could reach it to correct it, and it
  ::  would sit in the document looking like a string that matters.
  :-  %o
  %-  ~(urn by p.base)
  |=  [k=@t v=json]
  (fall (~(get by p.cur) k) v)
--
