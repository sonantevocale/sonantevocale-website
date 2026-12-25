<?php

// Defines
define( 'FL_CHILD_THEME_DIR', get_stylesheet_directory() );
define( 'FL_CHILD_THEME_URL', get_stylesheet_directory_uri() );

// Classes
require_once 'classes/class-fl-child-theme.php';

// Actions
add_action( 'wp_enqueue_scripts', 'FLChildTheme::enqueue_scripts', 1000 );

function wpb_login_logo() { ?>
    <style type="text/css">
        #login h1 a, .login h1 a {
        background-image: url(<?php echo esc_url( content_url( '/uploads/2019/06/logo_tr_basis_gr_kl.png' ) ); ?>);
        height:200px;
        width:200px;
        background-size: 200px 200px;
        background-repeat: no-repeat;
        padding-bottom: 10px;
        }
		body {
		background: #159957 !important;
		background: -webkit-linear-gradient(to right, #155799, #159957)!important;
		background: linear-gradient(to right, #155799, #159957)!important;
		}
		 #nav a, #backtoblog a{color:#000 !important;}
			
			
    </style>
<?php }
add_action( 'login_enqueue_scripts', 'wpb_login_logo' );

function wpb_login_logo_url() {
    return home_url();
}
add_filter( 'login_headerurl', 'wpb_login_logo_url' );
 
function wpb_login_logo_url_title() {
    return 'WS | Wilbert Schaapman | wp login ';
}
add_filter( 'login_headertitle', 'wpb_login_logo_url_title' );