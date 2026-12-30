// Diratna – Demo data

import Foundation

/// Demo data uploaded to Firestore from Profile → "Load demo data".
/// Events marked `isSample = false` are real Bahrain events for December 2026;
/// the rest are sample listings for the demo.
enum SeedData {

    /// Short helper that builds a date.
    private static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: y, month: m, day: day)) ?? Date()
    }

    /// Builds one demo item; `configure` sets the optional fields.
    private static func make(_ id: String, _ cat: ItemCategory,
                             _ title: (String, String), _ area: (String, String), _ place: (String, String),
                             _ about: (String, String), _ time: (String, String),
                             lat: Double, lng: Double, symbol: String,
                             configure: (inout Item) -> Void = { _ in }) -> Item {
        var item = Item(id: id, category: cat, titleAR: title.0, titleEN: title.1, areaAR: area.0, areaEN: area.1,
                        placeAR: place.0, placeEN: place.1, aboutAR: about.0, aboutEN: about.1,
                        timeAR: time.0, timeEN: time.1)
        item.latitude = lat
        item.longitude = lng
        item.symbol = symbol
        configure(&item)
        if let organizer = organizers[id] {
            item.organizerAR = organizer.ar
            item.organizerEN = organizer.en
            item.instagram = organizer.instagram
        }
        return item
    }

    static let items: [Item] = [
        // MARK: Events (open, bookable demo versions, no end date)
        make("muharraq-nights", .events, ("ليالي المحرق", "Muharraq Nights"), ("المحرق", "Muharraq"),
             ("مسار اللؤلؤ، المحرق القديمة", "Pearling Path, Old Muharraq"),
             ("ليالي المحرق ترجع على طول مسار اللؤلؤ المسجّل في اليونسكو: عروض شعبية، موسيقى، أسواق وورش، ضمن موسم احتفالات البحرين.",
              "Muharraq Nights returns along the UNESCO-listed Pearling Path: folk shows, music, markets and workshops, part of Celebrate Bahrain."),
             ("الخميس – السبت 5:00 م – 11:00 م", "Thu – Sat 5:00 PM – 11:00 PM"), lat: 26.2572, lng: 50.6119, symbol: "moon.stars") {
            $0.photoName = "muharraq_nights"; $0.weekdays = [5, 6, 7]; $0.price = 0; $0.bookable = true; $0.parkingPrice = 6.6 /* valet, same price as the parking note */; $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 3
        },
        make("wonder-festival", .events, ("مهرجان وِن و بكم", "Wonder Festival"), ("الصخير", "Sakhir"),
             ("حلبة البحرين الدولية", "Bahrain International Circuit"),
             ("النسخة السابعة من المهرجان: ألعاب وعروض وأكل وفعاليات للعائلة كل يوم من العصر لين نص الليل.",
              "The 7th edition: rides, shows, food and family fun every day from afternoon until midnight."),
             ("4:00 م – 12:00 ص", "4:00 PM – 12:00 AM"), lat: 26.0325, lng: 50.5106, symbol: "ferriswheel") {
            $0.photoName = "wonder_festival"; $0.price = 4.99; $0.bookable = true; $0.parkingPrice = 2; $0.isSample = true
            $0.rating = 4.5; $0.reviewCount = 2
        },
        make("horse-cup", .events, ("كأس البحرين الدولي لسباق الخيل", "Bahrain International Horse Racing Cup"),
             ("الرفاع", "Riffa"), ("نادي راشد للفروسية وسباق الخيل", "Rashid Equestrian & Horseracing Club"),
             ("سباق دولي بمناسبة العيد الوطني، مع فعاليات مصاحبة للعائلة.", "An international race for National Day, with family activities."),
             ("3:00 م – 7:00 م", "3:00 PM – 7:00 PM"), lat: 26.1290, lng: 50.5150, symbol: "trophy") {
            $0.photoName = "horse_racing"; $0.weekdays = [6, 7]; $0.price = 2.99; $0.bookable = true; $0.parkingPrice = 2; $0.isSample = true; $0.rating = 4.6; $0.reviewCount = 1
        },
        make("farmers-market", .events, ("سوق المزارعين البحريني", "Bahrain Farmers' Market"), ("البديع", "Budaiya"),
             ("حديقة البديع النباتية", "Budaiya Botanical Garden"),
             ("الموسم الرابع عشر: خضار وفواكه طازجة من مزارع بحرينية، عسل وأكلات شعبية كل سبت.",
              "The 14th season: fresh produce from Bahraini farms, honey and traditional food every Saturday."),
             ("السبت 7:00 ص – 12:00 ظ", "Sat 7:00 AM – 12:00 PM"), lat: 26.2153, lng: 50.4650, symbol: "leaf") {
            $0.seniorFriendly = true
            $0.photoName = "farmers_market"; $0.start = d(2026, 12, 5); $0.end = d(2027, 3, 31); $0.weekdays = [7]; $0.rating = 4.7; $0.reviewCount = 2
        },
        make("food-festival", .events, ("مهرجان الأكل", "Food Festival"), ("مدينة عيسى", "Isa Town"),
             ("بوليتكنك البحرين", "Bahrain Polytechnic"),
             ("نكهات من كل العالم: مطاعم بحرينية ناشئة، فود تركات، حلويات وعروض حية.",
              "Flavours from around the world: new Bahraini restaurants, food trucks, desserts and live shows."),
             ("الخميس – السبت 4:00 م – 11:00 م", "Thu – Sat 4:00 PM – 11:00 PM"), lat: 26.1736, lng: 50.5478, symbol: "fork.knife") {
            $0.photoName = "food_festival"; $0.weekdays = [5, 6, 7]; $0.price = 0; $0.isSample = true; $0.rating = 4.4; $0.reviewCount = 1
        },

        // MARK: Activities
        make("horse-riding", .activities, ("ركوب الخيل على البحر", "Beach Horse Riding"), ("الزلاق", "Zallaq"),
             ("الزلاق، المحافظة الجنوبية", "Zallaq, Southern Governorate"),
             ("ركوب خيل على ساحل البحرين مع مدربين محترفين وخيل هادية. يناسب المبتدئين.",
              "Ride along Bahrain's coast with trained guides and calm horses. Great for beginners."),
             ("يومياً 4:00 م – 7:00 م", "Daily 4:00 PM – 7:00 PM"), lat: 26.0450, lng: 50.4870, symbol: "figure.equestrian.sports") {
            $0.photoName = "horse_riding_detail"; $0.price = 2.99; $0.bookable = true; $0.subType = "horse"; $0.agesAR = "9 سنوات وفوق"; $0.agesEN = "9 years+"
            $0.rating = 4.7; $0.reviewCount = 2
        },
        make("pony-rides", .activities, ("ركوب البوني للصغار", "Pony Rides for Little Ones"), ("الزلاق", "Zallaq"),
             ("إسطبلات الزلاق", "Zallaq Stables"),
             ("جولة قصيرة على البوني مع مدرب يمسك الحبل طول الوقت. تجربة آمنة لأول مرة.",
              "A short pony ride with a trainer holding the lead the whole time. A safe first ride."),
             ("الجمعة والسبت 3:00 م – 6:00 م", "Fri & Sat 3:00 PM – 6:00 PM"), lat: 26.0470, lng: 50.4900, symbol: "hare") {
            $0.photoName = "pony_ride"; $0.price = 1.99; $0.bookable = true; $0.subType = "horse"; $0.audience = .kids; $0.weekdays = [6, 7]
            $0.agesAR = "4 – 10 سنوات"; $0.agesEN = "4 – 10 years"; $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 1
        },
        make("football-pitch", .activities, ("حجز ملعب كورة خماسي", "5-a-side Football Pitch"), ("مدينة عيسى", "Isa Town"),
             ("ملاعب مدينة عيسى الرياضية", "Isa Town Sports Pitches"),
             ("ملعب عشب صناعي مضاء بالليل، السعر للملعب كامل لمدة ساعة.", "A floodlit artificial-grass pitch, price is for the whole pitch per hour."),
             ("يومياً 4:00 م – 12:00 ص", "Daily 4:00 PM – 12:00 AM"), lat: 26.1700, lng: 50.5500, symbol: "soccerball") {
            $0.photoName = "football_pitch"; $0.price = 14.99; $0.bookable = true; $0.subType = "football"; $0.isSample = true; $0.rating = 4.5; $0.reviewCount = 1
        },
        make("kids-football", .activities, ("أكاديمية كورة للصغار", "Kids' Football Academy"), ("الرفاع", "Riffa"),
             ("نادي الرفاع", "Riffa Club"),
             ("تدريبات كورة مع مدربين معتمدين: مهارات، لياقة، ومباراة آخر كل حصة.", "Training with certified coaches: skills, fitness and a match at the end."),
             ("الأحد والثلاثاء 4:30 م", "Sun & Tue 4:30 PM"), lat: 26.1300, lng: 50.5550, symbol: "figure.soccer") {
            $0.photoName = "kids_football"; $0.price = 3.99; $0.bookable = true; $0.subType = "football"; $0.audience = .kids; $0.weekdays = [1, 3]
            $0.agesAR = "6 – 12 سنة"; $0.agesEN = "6 – 12 years"; $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 1
        },
        make("tennis", .activities, ("تنس للمبتدئين", "Tennis for Beginners"), ("الجفير", "Juffair"),
             ("نادي البحرين للتنس", "Bahrain Tennis Club"),
             ("حصة ساعة مع مدرب: المسكة والإرسال والضربات الأساسية. المضارب موفرة.", "A one-hour lesson: grip, serve and basic strokes. Rackets provided."),
             ("يومياً 5:00 م – 9:00 م", "Daily 5:00 PM – 9:00 PM"), lat: 26.2150, lng: 50.6000, symbol: "tennisball") {
            $0.photoName = "tennis_court"; $0.price = 9.99; $0.bookable = true; $0.subType = "tennis"; $0.isSample = true; $0.rating = 4.7; $0.reviewCount = 1
        },
        make("bike", .activities, ("ركوب السياكل", "Cycling"), ("المنامة", "Manama"), ("ممشى خليج البحرين", "Bahrain Bay Walk"),
             ("استأجر سيكل لمدة ساعة على الواجهة البحرية. يتوفر خوذ وسياكل للعيال.", "Rent a bike for an hour on the waterfront. Helmets and kids' bikes available."),
             ("يومياً 6:00 ص – 10:00 م", "Daily 6:00 AM – 10:00 PM"), lat: 26.2440, lng: 50.5870, symbol: "bicycle") {
            $0.photoName = "cycling"; $0.price = 1.49; $0.bookable = true; $0.subType = "bike"; $0.isSample = true; $0.rating = 4.5; $0.reviewCount = 1
        },
        make("desert-camp", .activities, ("ليلة تخييم في الصحراء", "Desert Camping Night"), ("الصخير", "Sakhir"),
             ("صحراء الصخير", "Sakhir Desert"),
             ("شوي تقليدي وموسيقى حية وجلسة عربية تحت النجوم.", "Traditional BBQ, live music and Arabic seating under the stars."),
             ("الخميس والجمعة 5:00 م – 11:00 م", "Thu & Fri 5:00 PM – 11:00 PM"), lat: 26.0300, lng: 50.5300, symbol: "tent") {
            $0.photoName = "desert_camping"; $0.price = 11.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [5, 6]; $0.isSample = true
            $0.rating = 4.8; $0.reviewCount = 1
        },
        make("bahrain-fort", .activities, ("زيارة قلعة البحرين", "Bahrain Fort Visit"), ("كرباباد", "Karbabad"),
             ("قلعة البحرين، كرباباد", "Bahrain Fort, Karbabad"),
             ("موقع تراث عالمي في اليونسكو. تمشّى على الأسوار وقت الغروب وزور المتحف.", "A UNESCO World Heritage Site. Walk the walls at sunset and visit the museum."),
             ("يومياً 8:00 ص – 8:00 م", "Daily 8:00 AM – 8:00 PM"), lat: 26.2335, lng: 50.5206, symbol: "building.columns") {
            $0.seniorFriendly = true
            $0.price = 0; $0.bookable = true; $0.photoName = "bahrain_fort_hero"; $0.subType = "heritage"; $0.rating = 4.9; $0.reviewCount = 1
        },
        make("escape-rooms", .activities, ("غرف الهروب", "Escape Rooms"), ("السيف", "Seef"), ("سيتي سنتر البحرين", "City Centre Bahrain"),
             ("حلّوا الألغاز مع ربعكم واطلعوا قبل ما يخلص الوقت.", "Work with your group to solve puzzles and escape before time runs out."),
             ("يومياً 4:00 م – 10:00 م", "Daily 4:00 PM – 10:00 PM"), lat: 26.2330, lng: 50.5530, symbol: "key") {
            $0.photoName = "escape_rooms"; $0.price = 7.99; $0.bookable = true; $0.parkingPrice = 5 /* Sprint 4: mall valet */; $0.subType = "adventure"; $0.isSample = true
        },
        make("color-run", .activities, ("سباق الألوان", "Color Run"), ("سار", "Saar"), ("سار", "Saar"),
             ("سباق ملوّن في الهواء الطلق مع الأهل والربع.", "Join a colourful outdoor run with friends and family."),
             ("الجمعة 4:00 م – 7:00 م", "Fri 4:00 PM – 7:00 PM"), lat: 26.1890, lng: 50.4830, symbol: "figure.run") {
            $0.photoName = "color_run"; $0.price = 5.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [6]; $0.isSample = true
        },
        make("beit-al-quran", .activities, ("زيارة بيت القرآن", "Beit Al Quran Visit"), ("المنامة", "Manama"), ("بيت القرآن، المنامة", "Beit Al Quran, Manama"),
             ("شوف مجموعة من مخطوطات القرآن والفن الإسلامي.", "Explore a collection of Quranic manuscripts and Islamic art."),
             ("تأكد من أوقات الزيارة", "Check visiting hours"), lat: 26.2380, lng: 50.5900, symbol: "book") {
            $0.seniorFriendly = true
            $0.price = 1; $0.bookable = true; $0.photoName = "beit_al_quran"; $0.subType = "heritage"; $0.isSample = true
        },
        make("dilmun-mounds", .activities, ("تلال دلمون", "Dilmun Mounds"), ("عالي", "A'ali"), ("عالي", "A'ali"),
             ("اكتشف تلال المدافن وتعرّف على حضارة دلمون القديمة.", "Discover the burial mounds and learn about the ancient Dilmun civilisation."),
             ("تأكد من أوقات الزيارة", "Check visiting hours"), lat: 26.1530, lng: 50.5150, symbol: "mountain.2") {
            $0.seniorFriendly = true
            $0.price = 0; $0.bookable = true; $0.photoName = "dilmun_mounds"; $0.subType = "heritage"; $0.isSample = true
        },
        make("museum-visit", .activities, ("زيارة المتحف الوطني", "National Museum Visit"), ("المنامة", "Manama"), ("متحف البحرين الوطني", "Bahrain National Museum"),
             ("قاعات عن تاريخ البحرين وتراثها والحياة اليومية.", "Explore galleries about Bahrain's history, traditions and daily life."),
             ("تأكد من أوقات الزيارة", "Check visiting hours"), lat: 26.2410, lng: 50.5990, symbol: "building.columns") {
            $0.seniorFriendly = true
            $0.price = 1; $0.bookable = true; $0.photoName = "museum_visit"; $0.subType = "heritage"; $0.isSample = true
        },

        // MARK: More activities (open all year, no end date)
        make("mangrove-kayak", .activities, ("كاياك بين أشجار القرم", "Mangrove Kayaking"), ("توبلي", "Tubli"),
             ("خليج توبلي", "Tubli Bay"),
             ("جولة كاياك هادية بين أشجار القرم مع مرشد. السترات والمجاديف علينا، وما تحتاج خبرة.",
              "A calm kayak tour through the mangroves with a guide. Life jackets and paddles included, no experience needed."),
             ("يومياً 7:00 ص – 10:00 ص", "Daily 7:00 AM – 10:00 AM"), lat: 26.1950, lng: 50.5800, symbol: "water.waves") {
            $0.price = 7.99; $0.bookable = true; $0.subType = "adventure"
            $0.agesAR = "10 سنوات وفوق"; $0.agesEN = "10 years+"; $0.isSample = true
        },
        make("dhow-cruise", .activities, ("رحلة بالمحمل وقت الغروب", "Sunset Dhow Cruise"), ("المحرق", "Muharraq"),
             ("مرسى المحرق", "Muharraq Marina"),
             ("ساعتين بالمحمل الخشبي حول المحرق وقت الغروب، مع قهوة وتمر وسوالف عن أيام الغوص.",
              "Two hours on a wooden dhow around Muharraq at sunset, with coffee, dates and pearling stories."),
             ("الخميس – السبت 4:30 م – 6:30 م", "Thu – Sat 4:30 PM – 6:30 PM"), lat: 26.2600, lng: 50.6180, symbol: "sailboat") {
            $0.seniorFriendly = true
            $0.price = 6.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [5, 6, 7]; $0.isSample = true
        },
        make("pearl-diving", .activities, ("تجربة الغوص على اللؤلؤ", "Pearl Diving Experience"), ("المحرق", "Muharraq"),
             ("هيرات المحرق", "Muharraq oyster beds"),
             ("انزل مع غواص محترف على هيرات اللؤلؤ، وافتح محارك بنفسك. يشمل المعدات والتدريب قبل النزول.",
              "Dive the oyster beds with a professional diver and open your own oysters. Gear and a safety briefing included."),
             ("الجمعة والسبت 8:00 ص – 12:00 ظ", "Fri & Sat 8:00 AM – 12:00 PM"), lat: 26.3000, lng: 50.6500, symbol: "figure.open.water.swim") {
            $0.price = 24.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [6, 7]
            $0.agesAR = "12 سنة وفوق"; $0.agesEN = "12 years+"; $0.isSample = true
        },
        make("karting", .activities, ("سباق الكارتينغ", "Karting"), ("الصخير", "Sakhir"),
             ("حلبة البحرين الدولية", "Bahrain International Circuit"),
             ("سباق كارتينغ 15 دقيقة على حلبة احترافية، مع خوذة وتعليمات السلامة.",
              "A 15-minute karting race on a professional track, with helmet and safety briefing."),
             ("يومياً 4:00 م – 11:00 م", "Daily 4:00 PM – 11:00 PM"), lat: 26.0325, lng: 50.5106, symbol: "car.side") {
            $0.price = 14.99; $0.bookable = true; $0.subType = "adventure"
            $0.agesAR = "13 سنة وفوق"; $0.agesEN = "13 years+"; $0.isSample = true
        },
        make("padel", .activities, ("حجز ملعب بادل", "Padel Court Booking"), ("السيف", "Seef"),
             ("ملاعب بادل السيف", "Seef Padel Courts"),
             ("ملعب بادل مغطى ومكيّف، السعر للملعب كامل لمدة ساعة. المضارب والكور متوفرة.",
              "An indoor, air-conditioned padel court, price is for the whole court per hour. Rackets and balls available."),
             ("يومياً 4:00 م – 12:00 ص", "Daily 4:00 PM – 12:00 AM"), lat: 26.2350, lng: 50.5450, symbol: "tennis.racket") {
            $0.price = 11.99; $0.bookable = true; $0.subType = "tennis"; $0.isSample = true
        },
        make("bowling", .activities, ("ليلة بولينغ", "Bowling Night"), ("الجفير", "Juffair"),
             ("مركز بولينغ الجفير", "Juffair Bowling Centre"),
             ("قيم بولينغ مع الأهل أو الربع، والأحذية مشمولة بالسعر.", "A bowling game with family or friends, shoes included."),
             ("يومياً 2:00 م – 12:00 ص", "Daily 2:00 PM – 12:00 AM"), lat: 26.2120, lng: 50.6050, symbol: "figure.bowling") {
            $0.price = 2.49; $0.bookable = true; $0.subType = "adventure"; $0.isSample = true
        },
        make("jarada-snorkel", .activities, ("رحلة سنوركل إلى جرادة", "Jarada Island Snorkel Trip"), ("المحرق", "Muharraq"),
             ("جزيرة جرادة", "Jarada Island"),
             ("رحلة بالقارب لجزيرة جرادة الرملية، سنوركل في مية صافية وغداء خفيف على الجزيرة.",
              "A boat trip to the Jarada sandbank: snorkelling in clear water and a light lunch on the island."),
             ("الجمعة 8:00 ص – 2:00 م", "Fri 8:00 AM – 2:00 PM"), lat: 26.2200, lng: 50.7600, symbol: "fish") {
            $0.price = 17.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [6]
            $0.agesAR = "8 سنوات وفوق"; $0.agesEN = "8 years+"; $0.isSample = true
        },
        make("archery", .activities, ("رماية بالسهام للمبتدئين", "Archery for Beginners"), ("مدينة عيسى", "Isa Town"),
             ("نادي مدينة عيسى", "Isa Town Club"),
             ("حصة ساعة مع مدرب: الوقفة والتصويب والسلامة. الأقواس والأسهم موفرة.",
              "A one-hour lesson with a coach: stance, aiming and safety. Bows and arrows provided."),
             ("الإثنين والأربعاء 5:00 م – 8:00 م", "Mon & Wed 5:00 PM – 8:00 PM"), lat: 26.1720, lng: 50.5470, symbol: "scope") {
            $0.price = 5.99; $0.bookable = true; $0.subType = "adventure"; $0.weekdays = [2, 4]
            $0.agesAR = "10 سنوات وفوق"; $0.agesEN = "10 years+"; $0.isSample = true
        },
        make("trampoline-park", .activities, ("حديقة الترامبولين", "Trampoline Park"), ("السيف", "Seef"),
             ("مجمع السيف", "Seef Mall"),
             ("ساعة نط ولعب للصغار على الترامبولين، مع مشرفين وجوارب مانعة للتزحلق.",
              "An hour of jumping and play for kids, with supervisors and grip socks."),
             ("يومياً 10:00 ص – 10:00 م", "Daily 10:00 AM – 10:00 PM"), lat: 26.2340, lng: 50.5400, symbol: "figure.play") {
            $0.price = 4.99; $0.bookable = true; $0.audience = .kids
            $0.agesAR = "4 – 14 سنة"; $0.agesEN = "4 – 14 years"; $0.isSample = true
        },
        make("tree-of-life", .activities, ("زيارة شجرة الحياة", "Tree of Life Visit"), ("الصخير", "Sakhir"),
             ("شجرة الحياة، صحراء الصخير", "Tree of Life, Sakhir Desert"),
             ("شجرة عمرها أكثر من 400 سنة واقفة لحالها في الصحراء. أحلى وقت قبل الغروب.",
              "A tree over 400 years old standing alone in the desert. Best just before sunset."),
             ("يومياً من الشروق إلى الغروب", "Daily 6:00 AM – 6:00 PM"), lat: 25.9940, lng: 50.5830, symbol: "tree") {
            $0.seniorFriendly = true
            $0.price = 0; $0.bookable = true; $0.subType = "heritage"; $0.isSample = true
        },
        make("heritage-houses", .activities, ("جولة البيوت التراثية في المحرق", "Muharraq Heritage Houses Walk"), ("المحرق", "Muharraq"),
             ("بيت الشيخ عيسى بن علي وبيت سيادي", "Shaikh Isa bin Ali House and Siyadi House"),
             ("جولة مشي بين البيوت القديمة: البادجير، الأبواب الخشب، وقصص تجار اللؤلؤ.",
              "A walk between the old houses: wind towers, wooden doors and stories of the pearl merchants."),
             ("السبت – الخميس 8:00 ص – 2:00 م", "Sat – Thu 8:00 AM – 2:00 PM"), lat: 26.2470, lng: 50.6140, symbol: "house") {
            $0.seniorFriendly = true
            $0.price = 0.5; $0.bookable = true; $0.subType = "heritage"; $0.weekdays = [1, 2, 3, 4, 5, 7]; $0.isSample = true
        },

        make("tandem-skydiving", .activities, ("سكاي دايفنغ تاندم", "Tandem Skydiving"), ("الصخير", "Sakhir"),
             ("مدرج الصخير الجنوبي", "Sakhir South Airfield"),
             ("قفزة تاندم من 10,000 قدم مع مدرب معتمد: شرح أرضي 20 دقيقة، وكل المعدات علينا، وإطلالة على البحرين كلها.",
              "A tandem jump from 10,000 ft with a certified instructor: a 20-minute ground briefing, all gear included, and a view over all of Bahrain."),
             ("الجمعة والسبت 6:00 ص – 11:00 ص", "Fri – Sat 6:00 AM – 11:00 AM"), lat: 26.0325, lng: 50.5106, symbol: "airplane") {
            $0.price = 179.99; $0.subType = "adventure"; $0.agesAR = "18 سنة وفوق"; $0.agesEN = "18 years+"
            $0.bookable = true; $0.weekdays = [6, 7]; $0.isSample = true
            $0.organizerAR = "سكاي هاي البحرين للمغامرات"; $0.organizerEN = "SkyHigh Adventures Bahrain"
        },

        make("paintball", .activities, ("بينت بول", "Paintball"), ("الصخير", "Sakhir"),
             ("ساحة بينت بول الصخير", "Sakhir Paintball Field"),
             ("مباراة بينت بول بين فريقين في ساحة فيها حواجز، مع خوذة وبدلة و100 طلقة.",
              "A team paintball match on a field with cover, with mask, suit and 100 balls."),
             ("يومياً 3:00 م – 10:00 م", "Daily 3:00 PM – 10:00 PM"), lat: 26.04, lng: 50.525, symbol: "target") {
            $0.price = 8.99; $0.subType = "adventure"; $0.agesAR = "12 سنة وفوق"; $0.agesEN = "12 years+"; $0.bookable = true; $0.isSample = true
        },
        make("jet-ski", .activities, ("جت سكي", "Jet Ski Ride"), ("أمواج", "Amwaj"),
             ("مرسى أمواج", "Amwaj Marina"),
             ("نص ساعة جت سكي مع سترة نجاة وشرح سريع قبل الانطلاق.",
              "A 30-minute jet ski ride, with life jacket and a quick briefing first."),
             ("يومياً 9:00 ص – 6:00 م", "Daily 9:00 AM – 6:00 PM"), lat: 26.292, lng: 50.665, symbol: "water.waves") {
            $0.price = 19.99; $0.subType = "adventure"; $0.agesAR = "16 سنة وفوق"; $0.agesEN = "16 years+"; $0.bookable = true; $0.isSample = true
        },
        make("paddleboard", .activities, ("التجديف وقوف", "Stand-up Paddleboarding"), ("الجفير", "Juffair"),
             ("شاطئ الجفير", "Juffair Beach"),
             ("ساعة تجديف وقوف على مية هادية مع مدرب. الألواح والسترات موفرة.",
              "An hour of paddleboarding on calm water with a coach. Boards and life jackets provided."),
             ("يومياً 7:00 ص – 11:00 ص", "Daily 7:00 AM – 11:00 AM"), lat: 26.21, lng: 50.61, symbol: "figure.surfing") {
            $0.price = 7.99; $0.subType = "adventure"; $0.agesAR = "10 سنوات وفوق"; $0.agesEN = "10 years+"; $0.bookable = true; $0.isSample = true
        },
        make("quad-bike", .activities, ("دبابات في الصحراء", "Desert Quad Biking"), ("الصخير", "Sakhir"),
             ("صحراء الصخير", "Sakhir Desert"),
             ("ساعة دباب بين الكثبان مع مرشد يمشي قدامكم، وخوذة لكل واحد.",
              "An hour on a quad bike over the dunes with a guide in front, and a helmet for everyone."),
             ("يومياً 3:00 م – 7:00 م", "Daily 3:00 PM – 7:00 PM"), lat: 26.02, lng: 50.54, symbol: "bicycle") {
            $0.price = 14.99; $0.subType = "adventure"; $0.agesAR = "14 سنة وفوق"; $0.agesEN = "14 years+"; $0.bookable = true; $0.isSample = true
        },
        make("climbing-wall", .activities, ("جدار التسلق", "Indoor Climbing Wall"), ("السيف", "Seef"),
             ("مركز التسلق، السيف", "Climbing Centre, Seef"),
             ("تسلّق جدران بمستويات مختلفة مع حبال أمان ومدرب يراقب طول الوقت.",
              "Climb walls of different levels with safety ropes and a coach watching the whole time."),
             ("يومياً 2:00 م – 10:00 م", "Daily 2:00 PM – 10:00 PM"), lat: 26.232, lng: 50.538, symbol: "figure.climbing") {
            $0.price = 6.99; $0.subType = "adventure"; $0.agesAR = "7 سنوات وفوق"; $0.agesEN = "7 years+"; $0.bookable = true; $0.isSample = true
        },
        make("mini-golf", .activities, ("ميني غولف", "Mini Golf"), ("السيف", "Seef"),
             ("مجمع السيف", "Seef Mall"),
             ("18 حفرة ميني غولف بأشكال ممتعة، تناسب العائلة كلها.",
              "An 18-hole mini golf course with fun obstacles, great for the whole family."),
             ("يومياً 10:00 ص – 11:00 م", "Daily 10:00 AM – 11:00 PM"), lat: 26.2345, lng: 50.541, symbol: "figure.golf") {
            $0.price = 2.99; $0.subType = "adventure"; $0.seniorFriendly = true; $0.bookable = true; $0.isSample = true
        },
        make("ice-skating", .activities, ("تزلج على الجليد", "Ice Skating"), ("السيف", "Seef"),
             ("حلبة التزلج، سيتي سنتر", "Ice Rink, City Centre"),
             ("ساعة تزلج على الجليد، الأحذية مشمولة ومدربين يساعدون المبتدئين.",
              "An hour on the ice, skates included and coaches to help beginners."),
             ("يومياً 10:00 ص – 10:00 م", "Daily 10:00 AM – 10:00 PM"), lat: 26.233, lng: 50.553, symbol: "figure.skating") {
            $0.price = 4.99; $0.subType = "adventure"; $0.bookable = true; $0.isSample = true
        },
        make("laser-tag", .activities, ("ليزر تاغ للصغار", "Laser Tag for Kids"), ("مدينة عيسى", "Isa Town"),
             ("مركز الألعاب، مدينة عيسى", "Fun Centre, Isa Town"),
             ("جولة ليزر تاغ 20 دقيقة في متاهة مضيئة، مع مشرفين.",
              "A 20-minute laser tag round in a glowing maze, with supervisors."),
             ("يومياً 2:00 م – 9:00 م", "Daily 2:00 PM – 9:00 PM"), lat: 26.175, lng: 50.546, symbol: "scope") {
            $0.price = 3.99; $0.audience = .kids; $0.agesAR = "6 – 14 سنة"; $0.agesEN = "6 – 14 years"; $0.bookable = true; $0.isSample = true
        },
        make("basketball-court", .activities, ("حجز ملعب سلة", "Basketball Court Booking"), ("الرفاع", "Riffa"),
             ("ملاعب الرفاع", "Riffa Courts"),
             ("ملعب سلة مضاء بالليل، السعر للملعب كامل لمدة ساعة.",
              "A floodlit basketball court, price is for the whole court per hour."),
             ("يومياً 4:00 م – 12:00 ص", "Daily 4:00 PM – 12:00 AM"), lat: 26.132, lng: 50.556, symbol: "basketball") {
            $0.price = 9.99; $0.bookable = true; $0.isSample = true
        },

        // MARK: More courses (every week, no end date)
        make("calligraphy", .courses, ("دورة الخط العربي", "Arabic Calligraphy Course"), ("المنامة", "Manama"),
             ("مركز الفنون، المنامة", "Arts Centre, Manama"),
             ("تعلّم أساسيات خط الرقعة والنسخ بالقلم والحبر مع خطاط. الأدوات علينا. الاشتراك شهري: 14.99 د.ب في الشهر، أربع حصص.",
              "Learn the basics of Ruq'ah and Naskh with pen and ink from a calligrapher. Tools included. Monthly subscription: BD 14.99 a month, four classes."),
             ("كل أحد 5:00 م – 7:00 م", "Every Sun 5:00 PM – 7:00 PM"), lat: 26.2370, lng: 50.5880, symbol: "pencil.and.scribble") {
            $0.seniorFriendly = true
            $0.weekdays = [1]; $0.capacity = 12; $0.price = 14.99; $0.bookable = true
            $0.audience = .adults; $0.agesAR = "12 سنة وفوق"; $0.agesEN = "12 years+"; $0.isSample = true
        },
        make("kids-swimming", .courses, ("دروس سباحة للصغار", "Kids' Swimming Lessons"), ("مدينة عيسى", "Isa Town"),
             ("مسبح مدينة عيسى", "Isa Town Pool"),
             ("حصص سباحة في مسبح مغطى مع مدربين معتمدين، مجموعات صغيرة حسب المستوى. الاشتراك شهري: 9.99 د.ب في الشهر.",
              "Lessons in an indoor pool with certified coaches, in small groups by level. Monthly subscription: BD 9.99 a month."),
             ("كل ثلاثاء وخميس 4:00 م – 5:00 م", "Every Tue & Thu 4:00 PM – 5:00 PM"), lat: 26.1710, lng: 50.5490, symbol: "figure.pool.swim") {
            $0.weekdays = [3, 5]; $0.capacity = 8; $0.price = 9.99; $0.bookable = true
            $0.audience = .kids; $0.agesAR = "5 – 12 سنة"; $0.agesEN = "5 – 12 years"; $0.isSample = true
        },

        // MARK: Courses
        make("padi-open-water", .courses, ("دورة الغوص المفتوح PADI", "PADI Open Water Diver Course"),
             ("أمواج", "Amwaj"), ("مارينا أمواج، رصيف 3", "Amwaj Marina, Pier 3"),
             ("أول رخصة غوص عالمية: أربعة أيام على عطلتي أسبوع تتعلم فيها أساسيات الغوص مع مدرب PADI معتمد. تبدأ بالتعلم الإلكتروني وجلسات المسبح، وتختم بأربع غطسات في بحر أمواج حتى عمق 18 متراً. المعدات كاملة علينا، وبطاقة PADI تصلك باسمك وتغوص فيها في أي مكان بالعالم.",
              "Your first worldwide diving licence: four days over two weekends learning to dive with a certified PADI instructor. You start with e-learning and pool sessions, then finish with four open-water dives off Amwaj down to 18 metres. All equipment is on us, and your PADI card arrives in your name and lets you dive anywhere in the world."),
             ("الجمعة والسبت 8:00 ص – 1:00 م، على عطلتي أسبوع", "Fri & Sat 8:00 AM – 1:00 PM, over two weekends"),
             lat: 26.2862, lng: 50.6556, symbol: "water.waves") {
            $0.price = 69.99; $0.subType = "sea"
            $0.agesAR = "12 سنة وفوق، بشرط سباحة 200 متر"; $0.agesEN = "12 years+, must swim 200 m"
            $0.bookable = true; $0.weekdays = [6]; $0.isSample = true // starts on Fridays, runs Fri + Sat
            $0.capacity = 8; $0.joined = 3
            $0.rating = 4.8; $0.reviewCount = 5
            // The organizer name and Instagram come from the organizers map below.
            $0.levelAR = "مبتدئ"; $0.levelEN = "Beginner"; $0.certificate = true
            $0.includesAR = ["مدرب PADI معتمد", "كل معدات الغوص", "التعلم الإلكتروني PADI eLearning",
                             "جلسات المسبح وأربع غطسات في البحر", "بطاقة PADI الدولية"]
            $0.includesEN = ["Certified PADI instructor", "All diving equipment", "PADI eLearning access",
                             "Pool sessions and four sea dives", "The international PADI card"]
            $0.requirementsAR = ["العمر 12 سنة وفوق", "سباحة 200 متر بدون توقف", "تعبئة الاستبيان الطبي قبل أول جلسة"]
            $0.requirementsEN = ["Age 12 or older", "Swim 200 m without stopping", "A medical form filled in before the first session"]
            $0.photoNames = ["item_padi-open-water", "padi_pool_training", "padi_dive_boat"]
        },
        make("cake-course", .courses, ("دورة تزيين الكيك", "Cake Decorating Course"), ("سار", "Saar"), ("مطبخ حلا، سار", "Hala Kitchen, Saar"),
             ("تعلّم خبز الكيك وتزيينه مع شيف محترفة. المكونات موفرة وتاخذ كيكتك معاك.", "Bake and decorate a cake with a professional chef. Ingredients provided."),
             ("كل سبت 4:00 م – 7:00 م", "Every Sat 4:00 PM – 7:00 PM"), lat: 26.1890, lng: 50.4830, symbol: "birthday.cake") {
            $0.womenOnly = true
            $0.photoName = "cake_decorating"; $0.weekdays = [7]; $0.capacity = 12; $0.price = 24.99; $0.bookable = true; $0.subType = "cooking"
            $0.audience = .adults; $0.agesAR = "14 سنة وفوق"; $0.agesEN = "14 years+"; $0.isSample = true; $0.rating = 4.9; $0.reviewCount = 2
        },
        make("little-chef", .courses, ("الطباخ الصغير: كب كيك", "Little Chef: Cupcakes"), ("سار", "Saar"), ("مطبخ حلا، سار", "Hala Kitchen, Saar"),
             ("العيال يخبزون الكب كيك ويزينونه، مع مريول وقبعة طباخ هدية.", "Kids bake and decorate cupcakes, with a free apron and chef's hat."),
             ("السبت 10:00 ص – 12:00 ظ", "Sat 10:00 AM – 12:00 PM"), lat: 26.1890, lng: 50.4830, symbol: "frying.pan") {
            $0.photoName = "cupcakes"; $0.weekdays = [7]; $0.capacity = 10; $0.price = 9.99; $0.bookable = true; $0.subType = "cooking"
            $0.audience = .kids; $0.agesAR = "6 – 12 سنة"; $0.agesEN = "6 – 12 years"; $0.isSample = true; $0.rating = 4.9; $0.reviewCount = 1
        },
        make("plumbing", .courses, ("أساسيات السباكة", "Plumbing Basics"), ("مدينة حمد", "Hamad Town"),
             ("مدينة حمد، المحافظة الشمالية", "Hamad Town, Northern Governorate"),
             ("تعلّم تصليح تسريب الحنفيات وانسداد المغاسل مع سباك معتمد. الأدوات موفرة.", "Fix leaking taps and blocked sinks with a certified plumber. Tools provided."),
             ("الإثنين 5:00 م – 7:00 م", "Mon 5:00 PM – 7:00 PM"), lat: 26.1153, lng: 50.5070, symbol: "wrench.and.screwdriver") {
            $0.photoName = "plumbing_basics"; $0.weekdays = [2]; $0.capacity = 15; $0.price = 19.99; $0.bookable = true; $0.subType = "home"
            $0.audience = .adults; $0.agesAR = "16 سنة وفوق"; $0.agesEN = "16 years+"; $0.isSample = true
        },
        make("first-aid", .courses, ("الإسعافات الأولية", "First Aid"), ("الرفاع", "Riffa"), ("الرفاع", "Riffa"),
             ("دورة عملية: الإنعاش القلبي، الاختناق والحروق. شهادة حضور.", "Hands-on: CPR, choking and burns. Certificate of attendance."),
             ("الإثنين 5:00 م – 8:00 م", "Mon 5:00 PM – 8:00 PM"), lat: 26.1300, lng: 50.5550, symbol: "cross.case") {
            $0.photoName = "first_aid"; $0.weekdays = [2]; $0.capacity = 20; $0.price = 9.99; $0.bookable = true; $0.subType = "safety"
            $0.audience = .adults; $0.agesAR = "15 سنة وفوق"; $0.agesEN = "15 years+"; $0.isSample = true; $0.rating = 4.7; $0.reviewCount = 1
        },
        make("mechanic-basics", .courses, ("أساسيات الميكانيكا", "Mechanic Basics"), ("سلماباد", "Salmabad"), ("سلماباد", "Salmabad"),
             ("تعلّم الفحص الدوري للسيارة وأساسيات صيانتها.", "Learn routine vehicle checks and the basics of maintaining your car."),
             ("الثلاثاء 5:00 م – 7:00 م", "Tue 5:00 PM – 7:00 PM"), lat: 26.1850, lng: 50.5230, symbol: "car") {
            $0.photoName = "mechanic_basics"; $0.weekdays = [3]; $0.capacity = 15; $0.price = 14.99
            $0.bookable = true; $0.subType = "home"; $0.audience = .adults; $0.isSample = true
        },
        make("home-fixing-kids", .courses, ("تصليحات البيت للصغار", "Home Fixing for Kids"), ("السنابس", "Sanabis"), ("السنابس", "Sanabis"),
             ("ورشة للعيال على تصليحات البيت البسيطة مع مدرب.", "Practise simple home repair skills in a guided workshop."),
             ("السبت 10:00 ص – 12:00 ظ", "Sat 10:00 AM – 12:00 PM"), lat: 26.2280, lng: 50.5480, symbol: "lightbulb") {
            $0.photoName = "home_fixing_kids"; $0.weekdays = [7]; $0.capacity = 12; $0.price = 11.99
            $0.bookable = true; $0.subType = "home"; $0.audience = .kids; $0.isSample = true
        },
        make("makeup-tutorial", .courses, ("دورة مكياج", "Makeup Tutorial"), ("سار", "Saar"), ("سار", "Saar"),
             ("تعلّمي أساسيات المكياج اليومي مع مدربة.", "Practise everyday makeup techniques with guidance from an instructor."),
             ("الأربعاء 5:00 م – 7:00 م", "Wed 5:00 PM – 7:00 PM"), lat: 26.1890, lng: 50.4830, symbol: "paintbrush") {
            $0.womenOnly = true
            $0.photoName = "makeup_tutorial"; $0.weekdays = [4]; $0.capacity = 10; $0.price = 17.99
            $0.bookable = true; $0.subType = "home"; $0.audience = .adults; $0.isSample = true
        },

        // MARK: New openings
        make("primark", .openings, ("بريمارك", "Primark"), ("السيف", "Seef"), ("سيتي سنتر البحرين", "City Centre Bahrain"),
             ("أول فرع لبريمارك في البحرين بالشراكة مع مجموعة الشايع. ملابس وأساسيات بأسعار معقولة.",
              "Primark's first store in Bahrain, with Alshaya Group. Affordable fashion and essentials."),
             ("يومياً 10:00 ص – 10:00 م", "Daily 10:00 AM – 10:00 PM"), lat: 26.2330, lng: 50.5530, symbol: "tshirt") {
            $0.photoName = "clothes_store"; $0.start = d(2026, 9, 23); $0.priceNoteAR = "$"; $0.priceNoteEN = "$"; $0.rating = 4.3; $0.reviewCount = 2
        },
        make("fereej-cafe", .openings, ("قهوة الفريج", "Fereej Café"), ("البسيتين", "Busaiteen"), ("البسيتين", "Busaiteen"),
             ("كافيه بحريني جديد بطابع الفريج القديم، قهوة مختصة وحلويات محلية.", "A new Bahraini café inspired by the old neighbourhood, specialty coffee and local sweets."),
             ("يومياً 7:00 ص – 1:00 ص", "Daily 7:00 AM – 1:00 AM"), lat: 26.2640, lng: 50.6100, symbol: "cup.and.saucer") {
            $0.photoName = "fereej_cafe"; $0.start = d(2026, 12, 3); $0.priceNoteAR = "$$"; $0.priceNoteEN = "$$"; $0.isSample = true
            $0.offerAR = "خصم 20٪ أول أسبوعين"; $0.offerEN = "20% off for the first two weeks"; $0.rating = 4.5; $0.reviewCount = 1
        },

        // MARK: Sprint 3 · Kids, seniors and women (F2 filters). Photos: Unsplash, free licence.
        make("kids-pottery", .courses, ("فخار الصغار في عالي", "Kids' Pottery in A'ali"), ("عالي", "A'ali"),
             ("قرية الفخار، عالي", "A'ali Pottery Village"),
             ("الصغار يشكّلون الطين على الدولاب مع خزّاف من عالي، ويرجعون البيت بقطعة من صنعهم.",
              "Kids shape clay on the wheel with an A'ali potter and take home a piece they made."),
             ("السبت 9:00 ص – 11:00 ص", "Sat 9:00 AM – 11:00 AM"), lat: 26.1550, lng: 50.5270, symbol: "hands.sparkles") {
            $0.photoName = "kids_pottery"; $0.price = 9.99; $0.bookable = true; $0.audience = .kids; $0.weekdays = [7]
            $0.agesAR = "6 – 12 سنة"; $0.agesEN = "6 – 12 years"; $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 1
        },
        make("kids-waterpark", .activities, ("يوم في الألعاب المائية", "Water Park Day"), ("الصخير", "Sakhir"),
             ("الصخير، المحافظة الجنوبية", "Sakhir, Southern Governorate"),
             ("زحاليق وألعاب مائية للصغار مع منقذين طول الوقت. لا تنسون واقي الشمس!",
              "Slides and splash zones for kids, with lifeguards on duty all day. Don't forget sunscreen!"),
             ("يومياً 10:00 ص – 6:00 م", "Daily 10:00 AM – 6:00 PM"), lat: 26.0300, lng: 50.5500, symbol: "figure.pool.swim") {
            $0.photoName = "kids_waterpark"; $0.price = 9.99; $0.bookable = true; $0.audience = .kids
            $0.agesAR = "3 سنوات وفوق"; $0.agesEN = "3 years+"; $0.isSample = true; $0.rating = 4.6; $0.reviewCount = 1
        },
        make("kids-wildlife", .activities, ("زيارة محمية العرين", "Al Areen Wildlife Park Visit"), ("الصخير", "Sakhir"),
             ("محمية العرين للحياة البرية", "Al Areen Wildlife Park"),
             ("جولة بالباص بين الزرافات والمها العربي والغزلان، مع شرح بسيط يناسب الأطفال.",
              "A bus tour past giraffes, Arabian oryx and gazelles, with a simple talk made for kids."),
             ("الأحد – الخميس 8:00 ص – 5:00 م", "Sun – Thu 8:00 AM – 5:00 PM"), lat: 25.9950, lng: 50.4950, symbol: "pawprint") {
            $0.photoName = "kids_wildlife"; $0.price = 0.99; $0.bookable = true; $0.audience = .kids; $0.weekdays = [1, 2, 3, 4, 5]
            $0.agesAR = "كل الأعمار"; $0.agesEN = "All ages"; $0.isSample = true; $0.rating = 4.7; $0.reviewCount = 1
        },
        make("seniors-park-walk", .activities, ("مشي الصباح في الحديقة", "Gentle Morning Park Walk"), ("الحد", "Hidd"),
             ("حديقة الأمير خليفة بن سلمان", "Prince Khalifa bin Salman Park"),
             ("مشي هادي على ممشى مستوي مع كراسي للراحة وقهوة بعد المشي.",
              "A calm walk on a flat path, with benches to rest and coffee afterwards."),
             ("يومياً 6:30 ص – 8:00 ص", "Daily 6:30 AM – 8:00 AM"), lat: 26.2300, lng: 50.6600, symbol: "figure.walk") {
            $0.seniorFriendly = true
            $0.price = 0; $0.bookable = true; $0.photoName = "seniors_park"; $0.agesAR = "55 سنة وفوق"; $0.agesEN = "55 years+"
            $0.isSample = true; $0.rating = 4.9; $0.reviewCount = 1
        },
        make("souq-stroll", .activities, ("جولة في سوق المنامة", "Manama Souq Stroll"), ("المنامة", "Manama"),
             ("باب البحرين", "Bab Al Bahrain"),
             ("جولة على مهل بين محلات البهارات والعطور والحلوى البحرينية، تبدأ من باب البحرين.",
              "An easy-paced stroll past spice, perfume and Bahraini sweets shops, starting at Bab Al Bahrain."),
             ("يومياً 5:00 م – 9:00 م", "Daily 5:00 PM – 9:00 PM"), lat: 26.2350, lng: 50.5760, symbol: "basket") {
            $0.seniorFriendly = true
            $0.price = 0; $0.bookable = true; $0.photoName = "seniors_souq"; $0.isSample = true; $0.rating = 4.6; $0.reviewCount = 1
        },
        make("arad-fort", .activities, ("زيارة قلعة عراد", "Arad Fort Visit"), ("المحرق", "Muharraq"),
             ("قلعة عراد", "Arad Fort"),
             ("قلعة من القرن الخامس عشر على البحر، أرضها مستوية وفيها جلسات وقت المغرب.",
              "A 15th-century fort by the sea, with level ground and seating at sunset."),
             ("السبت – الخميس 7:00 ص – 2:00 م", "Sat – Thu 7:00 AM – 2:00 PM"), lat: 26.2525, lng: 50.6265, symbol: "building.columns") {
            $0.seniorFriendly = true
            $0.price = 0.5; $0.bookable = true; $0.photoName = "arad_fort"; $0.isSample = true; $0.rating = 4.5; $0.reviewCount = 1
        },
        make("ladies-yoga", .activities, ("يوغا للسيدات على البحر", "Ladies' Beach Yoga"), ("أمواج", "Amwaj"),
             ("شاطئ جزر أمواج", "Amwaj Islands Beach"),
             ("جلسة يوغا للسيدات فقط مع مدربة، وقت الشروق على البحر. المستوى مبتدئ.",
              "A women-only yoga session with a female coach at sunrise by the sea. Beginner level."),
             ("الجمعة 6:00 ص – 7:00 ص", "Fri 6:00 AM – 7:00 AM"), lat: 26.2900, lng: 50.6600, symbol: "figure.yoga") {
            $0.womenOnly = true
            $0.photoName = "ladies_yoga"; $0.price = 5.99; $0.bookable = true; $0.audience = .adults; $0.weekdays = [6]
            $0.agesAR = "16 سنة وفوق"; $0.agesEN = "16 years+"; $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 1
        },
        make("ladies-sadu", .courses, ("ورشة السدو للسيدات", "Ladies' Sadu Weaving Workshop"), ("الجسرة", "Jasra"),
             ("مركز الجسرة للحرف اليدوية", "Al Jasra Handicraft Centre"),
             ("تعلّمي نسيج السدو البحريني على النول مع حرفية من الجسرة. المواد علينا.",
              "Learn Bahraini Sadu weaving on the loom with a Jasra craftswoman. Materials included."),
             ("الثلاثاء 4:00 م – 6:00 م", "Tue 4:00 PM – 6:00 PM"), lat: 26.1700, lng: 50.4600, symbol: "scissors") {
            $0.womenOnly = true
            $0.photoName = "ladies_sadu"; $0.price = 9.99; $0.bookable = true; $0.audience = .adults; $0.weekdays = [3]
            $0.agesAR = "14 سنة وفوق"; $0.agesEN = "14 years+"; $0.isSample = true; $0.rating = 4.9; $0.reviewCount = 1
        },

        // MARK: Meetups (fee covers the bus only)
        make("elders-meetup", .gatherings, ("صباحية الأجداد", "Grandparents' Morning"), ("المحرق", "Muharraq"),
             ("بيت الشيخ عيسى بن علي، المحرق", "Shaikh Isa bin Ali House, Muharraq"),
             ("يمعة أسبوعية لكبار السن: ريوق شعبي وسوالف وزيارة لمكان تراثي. الباص يمر عليكم ويرجعكم.",
              "A weekly meetup for seniors: traditional breakfast, chats and a heritage visit. The bus picks you up and drops you back."),
             ("كل أحد 9:00 ص", "Every Sunday 9:00 AM"), lat: 26.2470, lng: 50.6140, symbol: "cup.and.heat.waves") {
            $0.seniorFriendly = true
            $0.photoName = "elders_meetup"; $0.weekdays = [1]; $0.price = 1.5; $0.bookable = true; $0.capacity = 20; $0.joined = 14
            $0.groupAR = "كبار السن"; $0.groupEN = "Seniors"; $0.agesAR = "60 سنة وفوق"; $0.agesEN = "60 years+"
            $0.meetPointAR = "مجمع الرفاع 8:15 ص، مجمع السيف 8:40 ص"; $0.meetPointEN = "Riffa Mall 8:15 AM, Seef Mall 8:40 AM"
            $0.isSample = true; $0.rating = 4.9; $0.reviewCount = 1
        },
        make("girls-meetup", .gatherings, ("طلعة البنات", "Girls' Outing"), ("المحرق", "Muharraq"),
             ("ليالي المحرق، مسار اللؤلؤ", "Muharraq Nights, Pearling Path"),
             ("يمعة أسبوعية للبنات: كل خميس مكان جديد. مكان آمن تتعرفين فيه على بنات جدد.",
              "A weekly girls' meetup: somewhere new every Thursday. A safe space to meet new friends."),
             ("كل خميس 5:00 م", "Every Thursday 5:00 PM"), lat: 26.2572, lng: 50.6119, symbol: "person.2") {
            $0.womenOnly = true
            $0.photoName = "girls_meetup"; $0.weekdays = [5]; $0.price = 1.5; $0.bookable = true; $0.capacity = 25; $0.joined = 22
            $0.groupAR = "البنات"; $0.groupEN = "Girls"; $0.agesAR = "16 – 30 سنة"; $0.agesEN = "16 – 30 years"
            $0.meetPointAR = "جامعة البحرين 4:00 م، مجمع السيف 4:30 م"; $0.meetPointEN = "University of Bahrain 4:00 PM, Seef Mall 4:30 PM"
            $0.isSample = true; $0.rating = 4.8; $0.reviewCount = 1
        },
        make("youth-meetup", .gatherings, ("يمعة الشباب", "Youth Meetup"), ("الصخير", "Sakhir"),
             ("ملاعب الصخير ثم شوي في الصحراء", "Sakhir pitches, then a desert BBQ"),
             ("كل جمعة: مباراة كورة، بعدها شوي وجلسة في الصحراء.", "Every Friday: a football match, then BBQ in the desert."),
             ("كل جمعة 4:00 م", "Every Friday 4:00 PM"), lat: 26.0400, lng: 50.5200, symbol: "figure.soccer") {
            $0.photoName = "beach_group_meetup"; $0.weekdays = [6]; $0.price = 1.5; $0.bookable = true; $0.capacity = 30; $0.joined = 18
            $0.groupAR = "الشباب"; $0.groupEN = "Youth"; $0.agesAR = "16 – 30 سنة"; $0.agesEN = "16 – 30 years"
            $0.meetPointAR = "مدينة عيسى 3:30 م، مجمع الرفاع 3:50 م"; $0.meetPointEN = "Isa Town 3:30 PM, Riffa Mall 3:50 PM"
            $0.isSample = true; $0.rating = 4.7; $0.reviewCount = 1
        }
    ]

    static let reviews: [String: [Review]] = [
        "muharraq-nights": [
            Review(id: "r1", userId: "seed", userName: "فاطمة", rating: 5, text: "الأجواء خيال بعد المغرب، والبيوت القديمة مضوية. أنصح تروحون وسط الأسبوع."),
            Review(id: "r2", userId: "seed", userName: "علي", rating: 4, text: "حلوة وايد بس المواقف صعبة، الأحسن تبارك في مواقف السوق وتمشي."),
            Review(id: "r3", userId: "seed", userName: "مريم", rating: 5, text: "أخذت عيالي للورش واستانسوا، والأكل الشعبي لذيذ.")
        ],
        "horse-riding": [
            Review(id: "r1", userId: "seed", userName: "حسين", rating: 5, text: "المدربين متعاونين وأول مرة أركب وما خفت. وقت الغروب خيال!"),
            Review(id: "r2", userId: "seed", userName: "لطيفة", rating: 4, text: "التجربة حلوة بس المدة قصيرة شوي.")
        ],
        "cake-course": [
            Review(id: "r1", userId: "seed", userName: "شيماء", rating: 5, text: "الشيف صبورة وشرحها واضح، طلعت كيكتي أحلى من المتوقع!"),
            Review(id: "r2", userId: "seed", userName: "هدى", rating: 5, text: "تستاهل كل فلس.")
        ],
        "girls-meetup": [
            Review(id: "r1", userId: "seed", userName: "نورة", rating: 5, text: "رحت بروحي ورجعت وعندي 5 صديقات جدد.")
        ],
        "padi-open-water": [
            Review(id: "r1", userId: "seed", userName: "سلمان", rating: 5,
                   text: "خذت الرخصة هني وأنا أول مرة أغوص بحياتي. المدرب صبور ويشرح بالعربي والإنجليزي، وجلسات المسبح رفعت ثقتي قبل ما ننزل البحر."),
            Review(id: "r2", userId: "seed", userName: "دانة", rating: 5,
                   text: "التنظيم ممتاز: التعلم الإلكتروني أول، بعدين المسبح، بعدين البحر. شفنا قرقفان وأخطبوط في آخر غطسة!"),
            Review(id: "r3", userId: "seed", userName: "يوسف", rating: 4,
                   text: "الدورة قوية والمعدات جديدة، بس الماي بارد شوي في الشتاء. خذوا ويت سوت ثخين."),
            Review(id: "r4", userId: "seed", userName: "مهرة", rating: 5,
                   text: "سويتها مع أخوي وطلعنا الثنين بالبطاقة. أحلى شي إن المجموعة ثمانية بس، فالمدرب ملتفت لك طول الوقت."),
            Review(id: "r5", userId: "seed", userName: "راشد", rating: 5,
                   text: "أنصح فيها أي أحد يحب البحر. بطاقة PADI وصلتني خلال أسبوع، وغصت فيها بعدها في عُمان.")
        ]
    ]

    /// Sprint 4: who runs each sample listing (made-up providers and community hosts), by item id. Most have an
    /// Instagram account. Real places such as museums, forts and the wildlife park have none, so no account
    /// is invented for a real organization. Read when demo data is uploaded, and by `Item` for demo items
    /// saved in Firestore before organizers existed.
    /// Sprint 4: the made-up Instagram account names of the demo organizers (lowercase). They are shown
    /// but never opened (Item.instagramURL).
    nonisolated static let demoInstagram: Set<String> = Set(organizers.values.compactMap { $0.instagram?.lowercased() })

    nonisolated static let organizers: [String: DemoOrganizer] = {
        let list: [([String], DemoOrganizer)] = [
            (["padi-open-water"], DemoOrganizer(ar: "أكاديمية بلو ريف للغوص", en: "Blue Reef Diving Academy", instagram: "bluereef.diving.bh")),
            (["pony-rides"], DemoOrganizer(ar: "إسطبلات الريف", en: "Al Reef Stables", instagram: "alreef.stables")),
            (["football-pitch"], DemoOrganizer(ar: "ملاعب الخماسي", en: "Khamasi Pitches", instagram: "khamasi.pitches")),
            (["kids-football"], DemoOrganizer(ar: "أكاديمية النجوم الصغار لكرة القدم", en: "Little Stars Football Academy", instagram: "littlestars.academy")),
            (["tennis"], DemoOrganizer(ar: "أكاديمية إيس للتنس", en: "Ace Tennis Academy", instagram: "acetennis.bh")),
            (["bike"], DemoOrganizer(ar: "فريق دراجات الخليج", en: "Gulf Riders Cycling", instagram: "gulfriders.bh")),
            (["desert-camp"], DemoOrganizer(ar: "مخيمات الصخير", en: "Sakhir Camps", instagram: "sakhir.camps")),
            (["escape-rooms"], DemoOrganizer(ar: "غرف اللغز", en: "Riddle Rooms", instagram: "riddlerooms.bh")),
            (["mangrove-kayak"], DemoOrganizer(ar: "جولات كاياك توبلي", en: "Tubli Kayak Tours", instagram: "tubli.kayak")),
            (["dhow-cruise"], DemoOrganizer(ar: "رحلات الداو عند الغروب", en: "Sunset Dhow Trips", instagram: "sunsetdhow.bh")),
            (["pearl-diving"], DemoOrganizer(ar: "هيرات للغوص", en: "Hayrat Diving", instagram: "hayrat.diving")),
            (["padel"], DemoOrganizer(ar: "بادل بوينت", en: "Padel Point", instagram: "padelpoint.bh")),
            (["bowling"], DemoOrganizer(ar: "سترايك زون", en: "Strike Zone", instagram: "strikezone.bh")),
            (["jarada-snorkel"], DemoOrganizer(ar: "رحلات جرادة البحرية", en: "Jarada Boat Trips", instagram: "jarada.trips")),
            (["archery"], DemoOrganizer(ar: "أكاديمية الهدف للرماية", en: "Al Hadaf Archery Academy", instagram: "alhadaf.archery")),
            (["trampoline-park"], DemoOrganizer(ar: "سكاي هوب", en: "Sky Hop Trampoline Park", instagram: "skyhop.bh")),
            (["paintball"], DemoOrganizer(ar: "سبلات سكواد", en: "Splat Squad Paintball", instagram: "splatsquad.bh")),
            (["jet-ski"], DemoOrganizer(ar: "جت سكي أمواج", en: "Amwaj Jet Ski", instagram: "amwaj.jetski")),
            (["paddleboard"], DemoOrganizer(ar: "نادي الجفير للتجديف وقوفاً", en: "Juffair SUP Club", instagram: "juffair.sup")),
            (["quad-bike"], DemoOrganizer(ar: "جولات الكثبان", en: "Dunes Quad Tours", instagram: "dunes.quad")),
            (["climbing-wall"], DemoOrganizer(ar: "صالة القمة للتسلّق", en: "Al Qimma Climbing Gym", instagram: "alqimma.climbing")),
            (["mini-golf"], DemoOrganizer(ar: "هول إن ون", en: "Hole in One Mini Golf", instagram: "holeinone.bh")),
            (["laser-tag"], DemoOrganizer(ar: "ليزر لاند", en: "Laser Land Kids", instagram: "laserland.kids")),
            (["basketball-court"], DemoOrganizer(ar: "هوبس الرفاع", en: "Hoops Riffa", instagram: "hoops.riffa")),
            (["seniors-park-walk"], DemoOrganizer(ar: "مشاة الصباح", en: "Morning Walkers", instagram: nil)),
            (["souq-stroll"], DemoOrganizer(ar: "جولات المنامة", en: "Manama Walks", instagram: "manama.walks")),
            (["ladies-yoga"], DemoOrganizer(ar: "يوغا نسيم البحر", en: "Sea Breeze Yoga", instagram: "seabreeze.yoga")),
            (["calligraphy"], DemoOrganizer(ar: "مرسم الحرف", en: "Al Harf Studio", instagram: "alharf.studio")),
            (["kids-swimming"], DemoOrganizer(ar: "أكاديمية الدلفين للسباحة", en: "Dolphin Swim Academy", instagram: "dolphinswim.bh")),
            (["cake-course", "little-chef"], DemoOrganizer(ar: "مطبخ هلا", en: "Hala Kitchen", instagram: "hala.kitchen")),
            (["plumbing", "home-fixing-kids"], DemoOrganizer(ar: "ورشة مهارات البيت", en: "Home Skills Workshop", instagram: "homeskills.bh")),
            (["first-aid"], DemoOrganizer(ar: "مركز السلامة أولاً للتدريب", en: "Safety First Training", instagram: "safetyfirst.bh")),
            (["mechanic-basics"], DemoOrganizer(ar: "كراج التعلّم", en: "Learn Garage", instagram: "learn.garage")),
            (["makeup-tutorial"], DemoOrganizer(ar: "استوديو لمسة", en: "Lamsa Beauty Studio", instagram: "lamsa.studio")),
            (["kids-pottery"], DemoOrganizer(ar: "استوديو ركن الطين", en: "Clay Corner Studio", instagram: "claycorner.bh")),
            (["ladies-sadu"], DemoOrganizer(ar: "مجموعة السدو النسائية", en: "Sadu Women's Group", instagram: nil)),
            (["elders-meetup"], DemoOrganizer(ar: "ملتقى الأجداد", en: "Grandparents' Club", instagram: "ajdad.club")),
            (["girls-meetup"], DemoOrganizer(ar: "نزهات البنات", en: "Girls' Outings", instagram: "girls.outings.bh")),
            (["youth-meetup"], DemoOrganizer(ar: "شباب الصخير", en: "Sakhir Youth", instagram: "sakhir.youth")),
            (["req-req-karak"], DemoOrganizer(ar: "كرك بيت جدتي", en: "كرك بيت جدتي", instagram: "karak.jaddati")),
            (["req-req-photo"], DemoOrganizer(ar: "استوديو لقطة", en: "استوديو لقطة", instagram: "laqta.studio")),
        ]
        var byItem: [String: DemoOrganizer] = [:]
        for (ids, organizer) in list { for id in ids { byItem[id] = organizer } }
        return byItem
    }()

    static let requests: [ListingRequest] = {
        var a = ListingRequest(id: "req-karak", ownerId: "seed-owner", ownerName: "كرك بيت جدتي", kind: .shop,
                               title: "كرك بيت جدتي", area: "المحرق", place: "سوق القيصرية", dates: "4:00 PM – 12:00 AM",
                               price: 0, about: "كشك كرك وخبز رقاق بطابع شعبي.", contact: "39001122")
        var b = ListingRequest(id: "req-ad-riffa", ownerId: "seed-owner", ownerName: "مجمع الرفاع", kind: .ad,
                               title: "تخفيضات العيد الوطني", area: "الرفاع", place: "مجمع الرفاع", dates: "10:00 AM – 10:00 PM",
                               price: 0, about: "تخفيضات على أكثر من 80 محل بمناسبة العيد الوطني.", contact: "17770000")
        b.adPlacement = AdPlacement.home.rawValue; b.adDays = 7; b.adCost = 35
        var c = ListingRequest(id: "req-photo", ownerId: "seed-owner", ownerName: "استوديو لقطة", kind: .course,
                               title: "تصوير بالجوال للمبتدئين", area: "المنامة", place: "العدلية", dates: "5:00 PM – 7:00 PM",
                               price: 12, about: "ساعتين تتعلم فيها الإضاءة والتكوين وتعديل الصور.", contact: "33004455")
        a.createdAt = Date().addingTimeInterval(-3600)
        a.photoName = "girls_meetup"
        b.photoName = "home_evening"
        c.photoName = "phone_photography"
        a.instagram = "karak.jaddati"
        c.instagram = "laqta.studio"
        a.start = d(2026, 12, 15)
        b.start = d(2026, 12, 14); b.end = d(2026, 12, 20)
        c.start = d(2026, 12, 20); c.end = d(2026, 12, 20); c.capacity = 15
        return [a, b, c]
    }()
}

/// Sprint 4: a made-up activity provider or community host of a sample listing.
nonisolated struct DemoOrganizer: Sendable {
    let ar: String
    let en: String
    let instagram: String? // without "@"; nil = no Instagram account
}
