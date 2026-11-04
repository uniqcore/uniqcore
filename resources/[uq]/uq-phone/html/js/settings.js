UQ.Phone.Settings = {};
UQ.Phone.Settings.Background = "default-uqcore";
UQ.Phone.Settings.OpenedTab = null;
UQ.Phone.Settings.Backgrounds = {
    'default-uqcore': {
        label: "Standard UQCore"
    }
};

var PressedBackground = null;
var PressedBackgroundObject = null;
var OldBackground = null;
var IsChecked = null;

$(document).on('click', '.settings-app-tab', function(e){
    e.preventDefault();
    var PressedTab = $(this).data("settingstab");

    if (PressedTab == "background") {
        UQ.Phone.Animations.TopSlideDown(".settings-"+PressedTab+"-tab", 200, 0);
        UQ.Phone.Settings.OpenedTab = PressedTab;
    } else if (PressedTab == "profilepicture") {
        UQ.Phone.Animations.TopSlideDown(".settings-"+PressedTab+"-tab", 200, 0);
        UQ.Phone.Settings.OpenedTab = PressedTab;
    } else if (PressedTab == "numberrecognition") {
        var checkBoxes = $(".numberrec-box");
        UQ.Phone.Data.AnonymousCall = !checkBoxes.prop("checked");
        checkBoxes.prop("checked", UQ.Phone.Data.AnonymousCall);

        if (!UQ.Phone.Data.AnonymousCall) {
            $("#numberrecognition > p").html('Off');
        } else {
            $("#numberrecognition > p").html('On');
        }
    }
});


$(document).on(
    "click",
    "#phoneNumberSelect, #serialNumberSelect",
    function (e) {
        // Get the title of the clicked element
        var title = "";
        if ($(this).attr("id") == "phoneNumberSelect") {
            title = "Phone Number";
        } else {
            title = "Serial Number";
        }

        // get the result id of myPhoneNumber or mySerialNumber
        var textToCopy =
            $(this).attr("id") == "phoneNumberSelect"
                ? $("#myPhoneNumber").text()
                : $("#mySerialNumber").text();

        // Copying the text to clipboard using Clipboard.js
        var clipboard = new ClipboardJS(this, {
            text: function () {
                UQ.Phone.Notifications.Add(
                    "fas fa-phone",
                    "Copied " + title + "!",
                    textToCopy
                );
                return textToCopy;
            },
        });
    }
);

$(document).on('click', '#accept-background', function(e){
    e.preventDefault();
    var hasCustomBackground = UQ.Phone.Functions.IsBackgroundCustom();

    if (hasCustomBackground === false) {
        UQ.Phone.Notifications.Add("fas fa-paint-brush", "Settings", UQ.Phone.Settings.Backgrounds[UQ.Phone.Settings.Background].label+" is set!")
        UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
        $(".phone-background").css({"background-image":"url('/html/img/backgrounds/"+UQ.Phone.Settings.Background+".png')"})
    } else {
        UQ.Phone.Notifications.Add("fas fa-paint-brush", "Settings", "Personal background set!")
        UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
        $(".phone-background").css({"background-image":"url('"+UQ.Phone.Settings.Background+"')"});
    }

    $.post('https://uq-phone/SetBackground', JSON.stringify({
        background: UQ.Phone.Settings.Background,
    }))
});

UQ.Phone.Functions.LoadMetaData = function(MetaData) {
    if (MetaData.background !== null && MetaData.background !== undefined) {
        UQ.Phone.Settings.Background = MetaData.background;
    } else {
        UQ.Phone.Settings.Background = "default-uqcore";
    }

    var hasCustomBackground = UQ.Phone.Functions.IsBackgroundCustom();

    if (!hasCustomBackground) {
        $(".phone-background").css({"background-image":"url('/html/img/backgrounds/"+UQ.Phone.Settings.Background+".png')"})
    } else {
        $(".phone-background").css({"background-image":"url('"+UQ.Phone.Settings.Background+"')"});
    }

    if (MetaData.profilepicture == "default") {
        $("[data-settingstab='profilepicture']").find('.settings-tab-icon').html('<img src="./img/default.png">');
    } else {
        $("[data-settingstab='profilepicture']").find('.settings-tab-icon').html('<img src="'+MetaData.profilepicture+'">');
    }
}

$(document).on('click', '#cancel-background', function(e){
    e.preventDefault();
    UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
});

UQ.Phone.Functions.IsBackgroundCustom = function() {
    var retval = true;
    $.each(UQ.Phone.Settings.Backgrounds, function(i, background){
        if (UQ.Phone.Settings.Background == i) {
            retval = false;
        }
    });
    return retval
}

$(document).on('click', '.background-option', function(e){
    e.preventDefault();
    PressedBackground = $(this).data('background');
    PressedBackgroundObject = this;
    OldBackground = $(this).parent().find('.background-option-current');
    IsChecked = $(this).find('.background-option-current');

    if (IsChecked.length === 0) {
        if (PressedBackground != "custom-background") {
            UQ.Phone.Settings.Background = PressedBackground;
            $(OldBackground).fadeOut(50, function(){
                $(OldBackground).remove();
            });
            $(PressedBackgroundObject).append('<div class="background-option-current"><i class="fas fa-check-circle"></i></div>');
        } else {
            UQ.Phone.Animations.TopSlideDown(".background-custom", 200, 13);
        }
    }
});

$(document).on('click', '#accept-custom-background', function(e){
    e.preventDefault();

    UQ.Phone.Settings.Background = $(".custom-background-input").val();
    $(OldBackground).fadeOut(50, function(){
        $(OldBackground).remove();
    });
    $(PressedBackgroundObject).append('<div class="background-option-current"><i class="fas fa-check-circle"></i></div>');
    UQ.Phone.Animations.TopSlideUp(".background-custom", 200, -23);
});

$(document).on('click', '#cancel-custom-background', function(e){
    e.preventDefault();

    UQ.Phone.Animations.TopSlideUp(".background-custom", 200, -23);
});

// Profile Picture

var PressedProfilePicture = null;
var PressedProfilePictureObject = null;
var OldProfilePicture = null;
var ProfilePictureIsChecked = null;

$(document).on('click', '#accept-profilepicture', function(e){
    e.preventDefault();
    var ProfilePicture = UQ.Phone.Data.MetaData.profilepicture;
    if (ProfilePicture === "default") {
        UQ.Phone.Notifications.Add("fas fa-paint-brush", "Settings", "Standard avatar set!")
        UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
        $("[data-settingstab='profilepicture']").find('.settings-tab-icon').html('<img src="./img/default.png">');
    } else {
        UQ.Phone.Notifications.Add("fas fa-paint-brush", "Settings", "Personal avatar set!")
        UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
        $("[data-settingstab='profilepicture']").find('.settings-tab-icon').html('<img src="'+ProfilePicture+'">');
    }
    $.post('https://uq-phone/UpdateProfilePicture', JSON.stringify({
        profilepicture: ProfilePicture,
    }));
});

$(document).on('click', '#accept-custom-profilepicture', function(e){
    e.preventDefault();
    UQ.Phone.Data.MetaData.profilepicture = $(".custom-profilepicture-input").val();
    $(OldProfilePicture).fadeOut(50, function(){
        $(OldProfilePicture).remove();
    });
    $(PressedProfilePictureObject).append('<div class="profilepicture-option-current"><i class="fas fa-check-circle"></i></div>');
    UQ.Phone.Animations.TopSlideUp(".profilepicture-custom", 200, -23);
});

$(document).on('click', '.profilepicture-option', function(e){
    e.preventDefault();
    PressedProfilePicture = $(this).data('profilepicture');
    PressedProfilePictureObject = this;
    OldProfilePicture = $(this).parent().find('.profilepicture-option-current');
    ProfilePictureIsChecked = $(this).find('.profilepicture-option-current');
    if (ProfilePictureIsChecked.length === 0) {
        if (PressedProfilePicture != "custom-profilepicture") {
            UQ.Phone.Data.MetaData.profilepicture = PressedProfilePicture
            $(OldProfilePicture).fadeOut(50, function(){
                $(OldProfilePicture).remove();
            });
            $(PressedProfilePictureObject).append('<div class="profilepicture-option-current"><i class="fas fa-check-circle"></i></div>');
        } else {
            UQ.Phone.Animations.TopSlideDown(".profilepicture-custom", 200, 13);
        }
    }
});

$(document).on('click', '#cancel-profilepicture', function(e){
    e.preventDefault();
    UQ.Phone.Animations.TopSlideUp(".settings-"+UQ.Phone.Settings.OpenedTab+"-tab", 200, -100);
});


$(document).on('click', '#cancel-custom-profilepicture', function(e){
    e.preventDefault();
    UQ.Phone.Animations.TopSlideUp(".profilepicture-custom", 200, -23);
});